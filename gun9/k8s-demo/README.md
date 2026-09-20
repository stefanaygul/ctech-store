# k8s-demo — uygulama kodu ve pipeline

    uygulama/      siparis-servisi (express), Dockerfile
    chart/         Helm chart (Gun 8) — Demo 3'ten sonra gitops-config'e tasinir
    k8s/           migration Job sablonu (pipeline $VERSION'i yazar)
    smoke-test.sh  dagitim sonrasi hizli saglik kontrolu
    ci-adimlar/    pipeline'in gun boyunca aldigi haller (adim-0 .. adim-4)
    .gitlab-ci.yml aktif pipeline

Surum: uygulama/package.json "version" + kisa commit sha  -> 1.6.0-a3f5c9d
