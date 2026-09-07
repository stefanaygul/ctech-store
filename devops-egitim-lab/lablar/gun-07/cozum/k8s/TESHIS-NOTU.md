# Teşhis notları

Gün 7 Modül 4 labının çıktısı. Her vaka için önce teşhis, sonra düzeltme.

## Vaka 1
- Belirti (ne gördüm): `kubectl apply` hata verdi, hiç pod oluşmadı
- Hangi komut ipucu verdi: `kubectl apply` çıktısının kendisi (şema doğrulama)
- Kök neden: `ports` alanı container'ın değil pod spec'inin altında
- Düzeltme: `ports` bloğu container tanımının içine alındı
- Bu belirtiyi bir daha görürsem ilk bakacağım yer: apply çıktısındaki alan yolu

## Vaka 2
- Belirti (ne gördüm): Pod `ImagePullBackOff`
- Hangi komut ipucu verdi: `describe pod` → Events → "unauthorized"
- Kök neden: Özel registry projesinden çekiliyor ama `imagePullSecrets` yok
- Düzeltme: Deploy token'dan Secret üretildi ve pod spec'ine bağlandı
- Bu belirtiyi bir daha görürsem ilk bakacağım yer: `describe pod` Events

## Vaka 3
- Belirti (ne gördüm): Pod'lar `Running`, log temiz, Service yanıt vermiyor
- Hangi komut ipucu verdi: `get endpoints` → `<none>`
- Kök neden: Service selector'ı `surum: v2` arıyor, pod'ların etiketi `surum: v1`
- Düzeltme: Selector pod label'ıyla eşitlendi
- Bu belirtiyi bir daha görürsem ilk bakacağım yer: `get endpoints`

## Vaka 4
- Belirti (ne gördüm): Pod sürekli yeniden başlıyor, `RESTARTS` artıyor
- Hangi komut ipucu verdi: `describe pod` → `Last State: Terminated, Reason: OOMKilled`
- Kök neden: Bellek limiti 24Mi; uygulama açılışta bunu aşıyor
- Düzeltme: `resources.limits.memory` gerçekçi bir değere çıkarıldı
- Bu belirtiyi bir daha görürsem ilk bakacağım yer: `describe pod` Last State

## Vaka 5
- Belirti (ne gördüm): `CrashLoopBackOff`
- Hangi komut ipucu verdi: `logs --previous` → "Cannot find module"
- Kök neden: `command` var olmayan `src/main.js` dosyasını çalıştırıyor
- Düzeltme: Giriş noktası `src/index.js` olarak düzeltildi
- Bu belirtiyi bir daha görürsem ilk bakacağım yer: `logs --previous`

## Belirti - komut tablosu

| Belirti | İlk bakılacak | İkinci bakılacak | Tipik kök neden |
|---|---|---|---|
| `kubectl apply` hata veriyor, pod hiç yok | apply çıktısı | `kubectl explain <kind>.<alan>` | Alan yanlış seviyede |
| `ImagePullBackOff` | `describe pod` Events | registry erişimi | İmaj adı yanlış ya da kimlik yok |
| `CrashLoopBackOff` | `logs --previous` | `describe pod` | Uygulama açılışta ölüyor |
| `OOMKilled` | `describe pod` Last State | `resources.limits` | Bellek limiti gerçekçi değil |
| `Pending` | `describe pod` Events | `kubectl get nodes` | Kaynak yok ya da scheduler uygun düğüm bulamıyor |
| Pod `Running` ama Service yanıt vermiyor | `get endpoints` | selector ve pod label'ları | Selector uyuşmazlığı |
| `Running` ama `READY 0/1` | `describe pod` probe olayları | `logs` | Readiness probe geçmiyor (Gün 8) |
