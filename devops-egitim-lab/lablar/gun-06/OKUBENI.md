# Gün 6 — Infrastructure as Code ve Ansible

**Müfredat amacı:** Sunucu yapılandırmasını ve dağıtımı elle yapılan bir iş
olmaktan çıkarıp versiyonlanan, tekrarlanabilir ve pipeline'dan tetiklenen
bir sürece dönüştürmek.

**Gün sonu çıktısı:** Pipeline üzerinden tetiklenen, ön kontrol yapan, duman
testi çalıştıran ve başarısızlıkta otomatik geri alan bir dağıtım akışı.

| Modül | Lab | Süre |
|---|---|---|
| 1 · IaC kavramı ve Ansible temelleri | [Envanter ve ad-hoc komutlar](LAB-1-envanter-adhoc.md) | 30 dk |
| 2 · Playbook yazımı | [Playbook ve idempotency kanıtı](LAB-2-playbook-idempotency.md) | 40 dk |
| 3 · Role yapısı, Vault ve dağıtım | [Role, Vault ve kademeli dağıtım](LAB-3-role-vault.md) | 45 dk |
| 4 · Pipeline entegrasyonu ve ön kontrol | [Ön kontrol, duman testi, geri alma](LAB-4-pipeline-onkontrol.md) | 40 dk |

Toplam lab süresi: 155 dk.

## Eğitmen demosu

| Demo | Ne gösterir | Ne zaman |
|---|---|---|
| [`demo/01-yapilandirma-kaymasi.sh`](demo/01-yapilandirma-kaymasi.sh) | İki özdeş sunucunun elle müdahaleyle nasıl ayrıştığını ve tek komutla nasıl raporlandığını | Modül 1 anlatımının sonunda |

## Gün akışı önerisi

| Saat | Ne |
|---|---|
| 09:00 - 09:15 | Açılış, dünün doğrulaması |
| 09:15 - 10:00 | Modül 1 anlatım + drift demosu |
| 10:00 - 10:30 | Lab 1 |
| 10:30 - 10:45 | Ara |
| 10:45 - 11:25 | Modül 2 anlatım |
| 11:25 - 12:05 | Lab 2 |
| 12:05 - 13:00 | Öğle |
| 13:00 - 13:40 | Modül 3 anlatım |
| 13:40 - 14:25 | Lab 3 |
| 14:25 - 14:40 | Ara |
| 14:40 - 15:20 | Modül 4 anlatım |
| 15:20 - 16:00 | Lab 4 |
| 16:00 - 16:15 | Kapanış, `dogrula.sh` |

## Bugünün riski

**Hedef sunucular ayakta olmadan gün başlamaz.** `ctech-app1` ve `ctech-app2`
container'ları systemd çalıştırdıkları için `--privileged` ve cgroup
bağlaması gerektirir. Gün başında şunu çalıştırın:

```bash
docker ps --format '{{.Names}}\t{{.Status}}' | grep ctech-app
```

İki satır göremiyorsanız kurulum betiğini çalıştırın. Bu 10 dakikayı
öğleden sonra aramayın.

İkinci sık sorun **Vault parolasının satır sonu**dur. `echo 'parola' > .vault-pass`
dosyanın sonuna `\n` koyar; Ansible bunu tolere eder ama GitLab'a değişken
olarak yapıştırırken fazladan boşluk kalırsa `Decryption failed` alırsınız.

## Başlamadan önce

Gün 5'i tamamlayamadıysanız:

```bash
KATILIMCI=<kullanıcı-adınız> ~/lab/lablar/gun-06/gun-06-baslangic.sh
```

Betik Gün 5 sonu durumunu kurar. Hedef sunucuları ve SSH anahtarınızı
kendiniz hazırlamış olmalısınız.

## Gün sonunda

```bash
~/lab/lablar/gun-06/dogrula.sh
```

41 kontrolün tamamı geçmeli. GitLab'a bağlı olanlar (pipeline durumu)
runner'ınız kayıtlı değilse başarısız olur; gerisi yerelde geçmelidir.
