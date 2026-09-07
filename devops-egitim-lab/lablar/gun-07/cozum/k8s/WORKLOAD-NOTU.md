# Workload türleri notu

Gün 7 Modül 2 labının çıktısı.

| Nesne | Ne zaman kullanılır | Ctech Store'da hangi bileşen |
|---|---|---|
| Deployment | Durumsuz, birbirinin yerine geçebilen replica'lar. Pod adı önemsiz. | `api`, `web` |
| StatefulSet | Sabit pod adı, sabit ağ kimliği ve her pod'a ait kalıcı disk gerekiyorsa. | `postgres` (bugün Deployment, Gün 8'de düzeltilecek) |
| DaemonSet | Her düğümde tam bir kopya gerekiyorsa. | Gün 10'daki log toplayıcı (Promtail) |
| Job | Bir kez çalışıp bitmesi gereken iş. | Veri tabanı migration'ı, ürün sayımı |
| CronJob | Zamanlanmış, tekrarlayan iş. | Gecelik rapor, eski yayınların temizliği |

## Neden çıplak Pod yok

Çıplak Pod'un sahibi yoktur. Düğüm yeniden başlatıldığında ya da pod
silindiğinde geri gelmez. Üretimde her pod'un onu uzlaştıran bir
controller'ı olmalıdır.

## Init container ile sidecar farkı

| | Init container | Sidecar |
|---|---|---|
| Ne zaman çalışır | Ana container'lardan önce | Ana container ile birlikte |
| Biter mi | Bitmek zorunda | Pod yaşadığı sürece çalışır |
| Birden fazla varsa | Sırayla | Paralel |
| Tipik iş | Bağımlılık bekleme, migration, dosya hazırlama | Log toplama, proxy, sertifika yenileme |
