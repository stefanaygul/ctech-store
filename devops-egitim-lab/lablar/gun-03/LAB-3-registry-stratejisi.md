# Gün 3 · Modül 3 — Registry ve image sürüm stratejisi
## Lab: Etiketleme, değişmezlik ve retention

**Süre:** 35 dk · **Ön koşul:** Lab 1

### Modülden hatırlayın

- Etiket bir **işaretçidir**, kimlik değildir. Aynı etiket farklı içeriğe
  yeniden bağlanabilir.
- Digest (`sha256:...`) içeriğin kendisinden türetilir. **Değişmez** referans budur.
- `latest` en tehlikeli etikettir: hangi içeriği gösterdiği zamana bağlıdır.
- Kurumsal etiketleme genelde üçlüdür: commit SHA (izlenebilirlik),
  semantik sürüm (insan okunur), ortam etiketi (hangi ortamda ne çalışıyor).
- Golden image: kurum onaylı, güvenlik ajanları ve sertifikaları yüklü,
  düzenli yamalanan temel imaj.

### Ne yapacaksınız

Etiketin neden kimlik olmadığını **kendi elinizle kanıtlayacaksınız**.
Sonra üçlü etiketleme stratejisini uygulayıp retention'ın gizli tuzağını
göreceksiniz.

Deneyleri kendi projenizin registry'sinde değil, yerel bir test registry'sinde
yapacaksınız; böylece silme işlemleri gerçek deponuza zarar vermez.

### Başlamadan önce

```bash
cd ~/ctech-store
docker images ctech-api:v3 --format '{{.Size}}'
docker login registry.egitim.local:5050 -u <KATILIMCI>
```

### Adımlar

#### 1. Test registry'sini kaldırın (3 dk)

```bash
docker rm -f test-registry 2>/dev/null
docker run -d --name test-registry -p 5099:5000 \
  -e REGISTRY_STORAGE_DELETE_ENABLED=true registry:2
until curl -sf localhost:5099/v2/ >/dev/null; do sleep 2; done
echo "hazir"
```

`REGISTRY_STORAGE_DELETE_ENABLED` silme işlemini açar; varsayılan olarak kapalıdır.

#### 2. Etiketin değişebilir olduğunu kanıtlayın (7 dk)

Üç farklı içerikli imaj üretin:

```bash
mkdir -p /tmp/reg
for i in 1 2 3; do
  printf 'FROM alpine:3.20\nRUN echo "surum %s" > /surum.txt\n' "$i" > /tmp/reg/Dockerfile.$i
  docker build -q -f /tmp/reg/Dockerfile.$i -t localhost:5099/api:sha$i /tmp/reg
  docker push -q localhost:5099/api:sha$i
done
```

Digest okumak için bir yardımcı tanımlayın:

```bash
ACCEPT='application/vnd.oci.image.index.v1+json, application/vnd.oci.image.manifest.v1+json, application/vnd.docker.distribution.manifest.list.v2+json, application/vnd.docker.distribution.manifest.v2+json'
digest() {
  curl -s -I -H "Accept: ${ACCEPT}" "localhost:5099/v2/api/manifests/$1" \
    | tr -d '\r' | awk -F': ' 'tolower($1)=="docker-content-digest"{print $2}'
}
for t in sha1 sha2 sha3; do echo "$t -> $(digest $t)"; done
```

Gerçek çıktı:

```
sha1 -> sha256:8310336dddaad585549...
sha2 -> sha256:4ae43de0f75b76e9599...
sha3 -> sha256:95fba4d563ea8133ea8...
```

Farklı içerik, farklı digest. Şimdi `latest` etiketini önce sha1'e,
sonra sha3'e bağlayın:

```bash
docker tag localhost:5099/api:sha1 localhost:5099/api:latest
docker push -q localhost:5099/api:latest
echo "latest simdi -> $(digest latest)"

docker tag localhost:5099/api:sha3 localhost:5099/api:latest
docker push -q localhost:5099/api:latest
echo "latest simdi -> $(digest latest)"
```

Aynı etiket, iki farklı içerik. Çalışma kâğıdına yazın.

**Somut sonuç:** Bir Kubernetes manifestinde `image: api:latest` yazıyorsa,
o pod yeniden başladığında **başka bir yazılım** çalışabilir. Hangi sürümün
üretimde olduğunu söyleyemezsiniz.

#### 3. Digest ile değişmez referansı deneyin (5 dk)

```bash
D=$(digest sha2)
docker rmi localhost:5099/api:sha2 2>/dev/null
docker pull -q "localhost:5099/api@${D}"
docker run --rm "localhost:5099/api@${D}" cat /surum.txt
```

Gerçek çıktı:

```
surum 2
```

Digest ile çektiğinizde hangi içeriği aldığınız kesindir.

Kubernetes'te üretim manifestleri digest ile yazılabilir:
`image: api@sha256:...`. Okunabilirliği düşürür ama değişmezliği garanti eder.

#### 4. Retention tuzağını görün (7 dk)

`latest` şu an `sha3` ile aynı manifeste işaret ediyor. `sha3`'ü silin:

```bash
curl -s localhost:5099/v2/api/tags/list | python3 -m json.tool
curl -s -X DELETE "localhost:5099/v2/api/manifests/$(digest sha3)" \
  -o /dev/null -w "DELETE HTTP %{http_code}\n"
curl -s localhost:5099/v2/api/tags/list | python3 -m json.tool
```

Gerçek çıktı:

```
{"name": "api", "tags": ["latest", "sha1", "sha2", "sha3"]}
DELETE HTTP 202
{"name": "api", "tags": ["sha1", "sha2"]}
```

**`latest` de gitti.** Silme işlemi etiketi değil **manifesti** siler;
ona işaret eden tüm etiketler kaybolur.

Çalışma kâğıdına yazın: retention politikası yazarken bu neden önemli?

#### 5. Üçlü etiketleme stratejisini kendi imajınıza uygulayın (8 dk)

Şimdi gerçek registry'de çalışın. Aynı imajı üç etiketle işaretleyin.

```bash
cd ~/ctech-store
SHA=$(git rev-parse --short HEAD)
SURUM=$(node -p "require('./api/package.json').version")
IMAJ=registry.egitim.local:5050/egitim/<KATILIMCI>-ctech-store/api

docker build -t "$IMAJ:$SHA" -t "$IMAJ:$SURUM" -t "$IMAJ:main" api
docker push "$IMAJ:$SHA"
docker push "$IMAJ:$SURUM"
docker push "$IMAJ:main"
```

| Etiket | Ne işe yarar | Değişir mi |
|---|---|---|
| `$SHA` (commit SHA) | İzlenebilirlik: hangi koddan üretildi | Asla |
| `$SURUM` (2.0.0) | İnsan okunur sürüm | Asla (SemVer sözü) |
| `main` (dal adı) | Bu dalın son hâli | Her build'de |

Kural: **dağıtım manifestlerinde değişmeyen etiket kullanın.**
`main` ve `latest` yalnızca geliştirici kolaylığıdır.

Tarayıcıda **Deploy > Container Registry** bölümünde üç etiketi de görün.

#### 6. Temizleyin

```bash
docker rm -f test-registry
rm -rf /tmp/reg
docker rmi $(docker images 'localhost:5099/*' -q) 2>/dev/null
```

### Kendinizi kontrol edin

```bash
~/lab/lablar/gun-03/dogrula.sh 3
```

### Takılırsanız

| Belirti | Olası neden | Çözüm |
|---|---|---|
| `digest` fonksiyonu boş dönüyor | Accept başlığı eksik | OCI index media tipini de ekleyin |
| `DELETE` 405 dönüyor | Silme kapalı | Registry'yi `REGISTRY_STORAGE_DELETE_ENABLED=true` ile başlatın |
| `DELETE` 404 dönüyor | Digest yanlış | `digest` fonksiyonunun çıktısını kontrol edin |
| `docker push` "denied" | Yanlış proje yolu | Yol `egitim/<KATILIMCI>-ctech-store/api` olmalı |
| `docker pull` digest ile "not found" | Digest başka registry'den | Digest'i her registry için ayrı okuyun |
| Registry 5099 portu dolu | Başka bir servis kullanıyor | Farklı port seçin |

### Bitirdiyseniz

- GitLab'da **Settings > Packages and registries > Clean up image tags**
  bölümünü açın. Hangi kuralları yazabiliyorsunuz? `sha` ile başlayan
  etiketleri korurken `main` etiketini nasıl temizlersiniz?
- Bir **deploy token** oluşturun (**Settings > Repository > Deploy tokens**),
  yalnızca `read_registry` yetkisi verin ve onunla `docker login` deneyin.
  Push edebiliyor musunuz? Bu token Gün 7'de Kubernetes pull secret'ı olacak.
- `docker manifest inspect <imaj>` çalıştırın. Çok mimarili bir imajda
  kaç platform var? Bu neden bir "index" olarak adlandırılıyor?
- Golden image fikrini uygulayın: `FROM node:20-alpine` yerine kurumunuzun
  onaylı temel imajını koyduğunuzu varsayın. Base image güncellendiğinde
  bağımlı imajların otomatik yeniden build edilmesi nasıl tetiklenir?
