# Imaj olcum tablosu

Modul 4 ve Gun 3 Modul 1'de doldurulur. Sayilari kendi makinenizden alin; ornek degerler
referanstir, hedef degil.

## Olcum komutlari

```bash
# Boyut
docker images <etiket> --format '{{.Size}}'

# Katman sayisi
docker history <etiket> --format '{{.CreatedBy}}' | wc -l

# Build suresi (onbellek temiz)
time docker build --no-cache -t <etiket> api

# Build suresi (sadece kaynak degisti)
touch api/src/index.js && time docker build -t <etiket> api

# Calisan kullanici
docker run --rm --entrypoint sh <etiket> -c 'id'
```

## Tablo

| Olcu | v1 (Gun 2 Modul 3) | v2 (Gun 2 Modul 4) | v3 multi-stage (Gun 3 Modul 1) |
|---|---|---|---|
| Temel imaj | node:20.11-bullseye | | |
| Imaj boyutu | | | |
| Katman sayisi | | | |
| Build suresi (--no-cache) | | | |
| Build suresi (sadece kaynak degisti) | | | |
| Calisan kullanici | root | | |
| .dockerignore var mi | hayir | | |
| HIGH+CRITICAL bulgu (Gun 3 Modul 4) | | | |

## Referans olcumler

Bu degerler egitim hazirlanirken arm64 bir makinede olculmustur.
Kendi sayilariniz farkli cikacaktir; onemli olan **oran**dir.

| Olcu | v1 (Gun 2 Modul 3) | v2 (Gun 2 Modul 4) | v3 (Gun 3 Modul 1) |
|---|---|---|---|
| Temel imaj | node:20.11-bullseye | node:20.11-bullseye | node:20-alpine |
| Imaj boyutu | 1.44 GB | 1.46 GB | 218 MB |
| Calisan kullanici | root (uid 0) | app (uid 999) | app (uid 100) |
| HIGH+CRITICAL bulgu | 2601 | 2601 | 30 |

**Gun 2 Modul 4 boyutu dusurmedi, hatta 20 MB buyuttu.** Bu beklenen sonuctur ve
labin en onemli ciktisidir: kullanici olusturma bir katman daha ekler.
Gun 2 Modul 4'nin kazanci baska yerdedir - guvenlik (root yok), tekrarlanabilirlik
(`npm ci --omit=dev`) ve build suresi (onbellek dogru calisiyor).
Boyut kazanci Gun 3 Modul 1'de temel imaj degisince gelir: 1.46 GB -> 218 MB, yaklasik
yuzde 85 azalma.

## Sonuc cumlesi

Tabloyu doldurduktan sonra tek cumleyle yazin:

> "Imaj boyutunu ______ oraninda kucultuk. En buyuk katkiyi ______ yapti."
