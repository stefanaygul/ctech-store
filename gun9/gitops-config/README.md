# gitops-config — dagitim tanimlari

Uygulama kodu `k8s-demo` deposunda; bu repo yalnizca "cluster'da ne olmali" sorusunun cevabi.

    chart/                 ortak Helm chart (Gun 8'de yazildi)
    ortamlar/test/         test'e ozel values + surum.yaml
    ortamlar/uretim/       uretim'e ozel values + surum.yaml
    uygulamalar/           Argo CD Application tanimlari (ajana ne izleyecegini soyler)

Kurallar:
- Pipeline yalnizca `ortamlar/test/surum.yaml` dosyasini yazar.
- `ortamlar/uretim/surum.yaml` yalnizca merge request ile degisir.
- Hangi ortamda hangi surum var? -> ilgili surum.yaml'i acin. Kimseye sormaya gerek yok.
