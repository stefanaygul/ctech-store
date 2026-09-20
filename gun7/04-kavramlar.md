# Gun 7 - kavramlar, kisa kisa

## Reconciliation

Istenen durum (manifest) ile mevcut durum surekli karsilastirilir; fark
kapatilir. Pod silinince yenisinin gelmesi bunun somut hali. Terraform
tetiklenince calisir; Kubernetes surekli bakar.

## kind

Gercek Kubernetes, her node bir Docker container. Uretim degil; ogrenme ve
yerel gelistirme. Manifest ve kubectl birebir tasinir.

## kubectl (alti komut)

`get`, `describe`, `logs`, `apply -f`, `delete`, `exec`. Bozuksa ilk
`describe` — Events en altta.

## Running vs Ready

Running: process ayakta. Ready: trafik alabilir (readiness). 0/1 = ayakta ama
trafik yok. Gun 8'de probe ile derinlesir.

## Manifest dort bolum

`apiVersion`, `kind`, `metadata`, `spec`. `status` siz yazmazsiniz; cluster
doldurur.

## Etiket ve selector

Deployment pod'lari etiketle bulur; Service de pod etiketini hedefler
(Deployment adini degil). Uyusmazlik = sessiz hata (bos endpoints).

## Service uc port

`port` (cluster ici), `targetPort` (container), `nodePort` (disari / kind
hostPort eslesmesi).

## apply

Deklaratif: yoksa yarat, varsa farki uygula. Idempotent. Manifest'ten alan
silmek cluster'dan da kaldirir (Terraform'a benzer; Ansible'dan farkli).

## YAML tuzaklari

Girinti bosluk (tab degil); `1.10` tirnaksız sayi olur; `yes`/`no` boolean;
cok belgeli dosya `---` ile.

## Teşhis sirasi (Modül 4)

`get` -> `describe` (Events) -> `logs` / `logs --previous` -> `get endpoints`
/ etiketler. ImagePullBackOff, CrashLoopBackOff, Pending ayri hikayeler.
