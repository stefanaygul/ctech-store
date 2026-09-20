# Evde uygulama (Gun 9)

Kendi dagitim repo'nuzu kurun ve ajani baglayin:

1. Kendi uygulamaniz icin (Gun 7-8'de yazdiginiz chart) bir `gitops-config` reposu: `chart/`, `ortamlar/test`, `ortamlar/uretim`, `uygulamalar/`.
2. kind cluster'inizda Argo CD; iki `Application` (test, uretim), `selfHeal: true`, `prune: true`.
3. Drift testi: `kubectl scale` -> geri alindi mi?
4. Bir surum degisikligini `surum.yaml` uzerinden test'e, MR ile uretime tasiyin.
5. Bonus: Kyverno kurup root yasagini Audit -> Enforce yapin; kendi chart'iniz geciyor mu? (`runAsNonRoot: true`, sayisal `runAsUser`)

Cozum: egitmenin `gitops-config` reposu (`http://gitlab.local:8929/root/gitops-config`).

Yarin sabah sorulacak: takildiginiz yer neresiydi?
