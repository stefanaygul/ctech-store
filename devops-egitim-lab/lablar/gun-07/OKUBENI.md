# Gün 7 — Kubernetes Temelleri

**Müfredat amacı:** Container'ları tek sunucuda elle çalıştırmaktan, bir
cluster'ın istenen durumu sürekli uzlaştırdığı modele geçmek.

**Gün sonu çıktısı:** Cluster üzerinde çalışan ve dışarıdan erişilebilen bir
uygulama.

| Modül | Lab | Süre |
|---|---|---|
| 1 · Mimari ve çalışma mantığı | [Cluster ve uzlaştırma döngüsü](LAB-1-cluster-ve-uzlastirma.md) | 35 dk |
| 2 · Temel workload nesneleri | [Deployment, init container, self-healing](LAB-2-workload-nesneleri.md) | 40 dk |
| 3 · Service discovery ve networking | [Service, Ingress, headless service](LAB-3-service-ingress.md) | 40 dk |
| 4 · Sorun giderme pratiği | [Beş bozuk manifest](LAB-4-sorun-giderme.md) | 45 dk |

Toplam lab süresi: 160 dk.

## Eğitmen demosu

| Demo | Ne gösterir | Ne zaman |
|---|---|---|
| [`demo/01-uzlastirma-dongusu.sh`](demo/01-uzlastirma-dongusu.sh) | Pod silinince kimin geri getirdiğini; ReplicaSet elle küçültülünce Deployment controller'ın geri çektiğini | Modül 1 anlatımının sonunda |

Demo `KUBECTL` ve `NS` değişkenleriyle çalışır:

```bash
KUBECTL="kubectl" NS=ctech-demo ~/lab/lablar/gun-07/demo/01-uzlastirma-dongusu.sh
```

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:05 | Modül 1 anlatım + uzlaştırma demosu |
| 10:05 - 10:40 | Lab 1 |
| 10:40 - 10:55 | Ara |
| 10:55 - 11:35 | Modül 2 anlatım |
| 11:35 - 12:15 | Lab 2 |
| 12:15 - 13:10 | Öğle |
| 13:10 - 13:50 | Modül 3 anlatım |
| 13:50 - 14:30 | Lab 3 |
| 14:30 - 14:45 | Ara |
| 14:45 - 15:15 | Modül 4 anlatım |
| 15:15 - 16:00 | Lab 4 (beş vaka, vaka başına ~8 dk) |
| 16:00 - 16:15 | Kapanış, `dogrula.sh` |

## Bugünün riski

**Cluster kurulumu güne yayılmamalı.** Modül 1 labında cluster ayağa
kalkmayan katılımcı bütün günü kaybeder. İlk yirmi dakikada herkesin
`kubectl get nodes` çıktısını görün.

İkinci risk **registry erişimi**: `registries.yaml` yazılmadıysa Modül 2'de
`ImagePullBackOff` alınır ve bu, öğretilmek istenen şey olmadığı için
zaman kaybıdır. Modül 1 adım 6 bunu erken yakalar; atlamayın.

Üçüncü risk **Modül 4'ün süresi**. Beş vaka için 45 dakika var; vaka başına
8 dakika. Katılımcı 10 dakikada teşhis koyamadıysa ipucu verin, çözümü
gösterin ve sonrakine geçin. Amaç beş vakayı da bitirmek değil, belirti-komut
eşlemesini kurmak.

## Başlamadan önce

Gün 6'yı tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-07/gun-07-baslangic.sh
```

## Gün sonunda

```bash
~/lab/lablar/gun-07/dogrula.sh
```

34 kontrolün tamamı geçmeli.
