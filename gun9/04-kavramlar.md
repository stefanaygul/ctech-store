# Gun 9 - Kavramlar (kisa anlatim notlari)

**Push vs pull.** Push: pipeline cluster'a baglanir (credential CI'da; cluster disaridan erisilebilir; pipeline disi degisiklik gorunmez). Pull: cluster icindeki ajan Git'i izler (credential cluster'da kalir; surekli karsilastirma). "Ajan Git'e gidiyor, Git ajana gelmiyor."

**GitOps'un dort ilkesi.** (1) Istenen durum bildirimsel. (2) Surumlu tek dogru kaynak: repo. (3) Onaylanan degisiklik otomatik uygulanir. (4) Ajan surekli izler, farki kapatir. Gun 7'deki reconciliation dongusunun bir ust katmanda tekrari.

**Argo CD terimleri.** `Application`: ajana "su repodaki su yolu, su cluster'in su namespace'ine" tanimi. `Synced/OutOfSync`: repo ile cluster ayni mi. `Healthy/Progressing/Degraded`: nesneler saglikli mi. `selfHeal`: elle degisiklik geri alinir. `prune`: repodan silinen cluster'dan silinir. `Refresh`: repoyu simdi kontrol et (varsayilan 3 dk'da bir). Acil durum: sync policy'yi kapat, mudahale et, repoya yaz, ac.

**Repo yapisi.** Uygulama kodu ve dagitim tanimi ayri repo (yetki, dongu, temizlik). Ortam = dizin (branch degil). Surum ayri dosyada; pipeline yalnizca onu yazar. Promosyon = dosya kopyalama + MR (onay kaydi).

**Dagitim sonrasi dogrulama.** Rollout bekle (`kubectl rollout status`) -> smoke test (3-5 uc nokta, yeni surumun cevap verdigini dogrula) -> metrik (yarin) -> karar. Otomatik geri almanin riski: yanlis esik.

**Deployment stratejileri.** Rolling (varsayilan, iki surum yan yana), blue-green (iki ortam, anlik geri alma, 2x kaynak), canary (yuzde ile, metrik sart). Geri alma uygulamayi alir, veritabanini almaz: sema degisikligi 3 surume yayilir (ekle -> ikisini destekle -> eskiyi kaldir).

**RBAC.** Role (namespace), ClusterRole (cluster), RoleBinding/ClusterRoleBinding (kime), ServiceAccount (uygulama/otomasyon kimligi). Her pod bir SA ile calisir; gereksizse token'i baglama. `kubectl auth can-i ... --as=system:serviceaccount:<ns>:<sa>`. Pipeline SA'si: kendi namespace'inde `edit`, asla cluster-admin.

**Politika zorlama (Kyverno).** Admission webhook: istek uygulanmadan once kontrol. `Audit` = rapora yaz, gecir. `Enforce` = reddet, gerekceyi kullaniciya dondur. Once Audit, sonra Enforce (Gun 5 quality gate modeli). Tipik kurallar: root yasagi, kaynak tanimi zorunlu, etiket zorunlu, sadece kurumsal registry, imza dogrulama. Deployment'lar icin otomatik pod kurali (autogen).

**Secret tarama (gitleaks).** Commit'te ve **tum gecmiste** arar. Bulunan sir silinmez, iptal edilir (rotate); bulgu fingerprint ile kapatilir (`.gitleaksignore`). `--redact`: log'a sir yazma.

**Bagimlilik taramasi (trivy fs).** Lock dosyasindaki tum (transitive) paketler bilinen CVE'lerle karsilastirilir. Gun 4'te `--pkg-types os` ile OS paketlerine bakmistik; uygulama katmani bugun.

**SBOM (syft).** Image icindeki bilesenlerin makine okunur listesi (SPDX/CycloneDX). Yeni CVE cikinca "hangi image'lar etkilendi" sorusu dakikalar alir. Artifact olarak sakla.

**Imzalama (cosign).** Imza digest uzerine (icerik degisirse gecersiz). Ozel anahtar pipeline'da, public anahtar cluster politikasinda. Kyverno `verifyImages`: imzasiz image ile pod olusmaz. Kapali lab'da Rekor (seffaflik logu) kapali.

**Guvenlik zinciri.** Commit (secret, statik analiz) -> Build (bagimlilik) -> Image (zafiyet, SBOM) -> Registry (imza, erisim) -> Deploy (politika, imza dogrulama) -> Runtime (izleme, ag). Her halka oncekinin bulamadigini yakalar; tek kontrole guvenme.

**Bulgu disiplini.** Tek sahip, is takibi, onceliklendirme kriteri yazili, istisnalar gerekceli ve sureli, olcu: kapatma suresi/trend, yanlis pozitif yuksekse kural setini daralt.
