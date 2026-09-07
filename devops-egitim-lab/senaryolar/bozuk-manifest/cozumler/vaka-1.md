# Vaka 1 - Pod hic olusmuyor

**Tek cumlelik teshis:** `ports` alani container'in degil pod spec'inin altinda
kaldigi icin Deployment hic olusturulamiyor.

## Belirti

`kubectl apply` sirasinda hata doner ve Deployment yaratilmaz. Service yaratilir;
bu yuzden `kubectl get svc` bir sey gosterirken `kubectl get pods` bos doner.
Katilimcilarin bir kismi "servis var ama pod yok" diye Service'i incelemeye baslar,
oysa sorun apply ciktisinda yazmaktadir.

## Teshis akisinda ipucunun ciktigi adim

**Adim 0 - apply ciktisinin kendisi.** `describe` ya da `logs`'a gerek yok.
Bu vakanin ogrettigi sey: `kubectl apply` ciktisini okumadan sonraki komuta gecmemek.

Gercek cikti:

```
namespace/ctech-bozuk created
service/vaka1-api created
Error from server (BadRequest): error when creating "STDIN": Deployment in version "v1" \
cannot be handled as a Deployment: strict decoding error: unknown field "spec.template.spec.ports"
```

Anahtar kelime: `unknown field "spec.template.spec.ports"`.

## Kok neden

```yaml
    spec:
      containers:
        - name: api
          image: ...
          env:
            - name: DB_HOST
              value: postgres
      ports:                 # <-- HATA: iki seviye disarida
        - containerPort: 3000
```

`ports` container'in bir alanidir, pod spec'inin degil. Girinti hatasi YAML acisindan
gecerli oldugu icin editor uyarmaz; hatayi API sunucusu yakalar.

## Duzeltme

`ports` blogunu `image`/`env` ile ayni seviyeye, yani container'in altina alin:

```yaml
    spec:
      containers:
        - name: api
          image: ...
          ports:
            - containerPort: 3000
          env:
            - name: DB_HOST
              value: postgres
```

## Dogrulama

```bash
kubectl -n ctech-bozuk get deploy vaka1-api
kubectl -n ctech-bozuk get pods -l app=vaka1-api
```

## Sahada nerede gorulur

Elle YAML duzenlenen her yerde. En sik hali: bir bloku kopyalayip yapistirdiktan sonra
girintiyi duzeltmeyi unutmak. Onlem: `kubectl apply --dry-run=server -f dosya.yaml`
komutunu commit oncesi calistirmak, CI'da bu adimi zorunlu kilmak.
