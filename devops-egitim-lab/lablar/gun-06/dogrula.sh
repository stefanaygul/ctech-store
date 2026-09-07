#!/usr/bin/env bash
#
# Gun 6 dogrulama. Modul numarasina gore calisir.
#   ./dogrula.sh        # gunun tum modulleri
#   ./dogrula.sh 3      # sadece Modul 3
#
set -uo pipefail

REPO="${REPO:-${HOME}/ctech-store}"
MODUL="${1:-hepsi}"
GECEN=0; TOPLAM=0
ANS="${REPO}/ansible"
CI="${REPO}/.gitlab-ci.yml"

pass() { printf '[PASS] %s\n' "$1"; GECEN=$((GECEN + 1)); }
fail() { printf '[FAIL] %s\n' "$1"; }
kontrol() {
  local aciklama="$1" fail_mesaji="$2"; shift 3
  TOPLAM=$((TOPLAM + 1))
  if "$@" >/dev/null 2>&1; then pass "${aciklama}"; else fail "${fail_mesaji}"; fi
}
# Ansible'i katilimcinin dizininde calistirir.
ans() { ( cd "${ANS}" && "$@" ); }

[[ -d "${REPO}" ]] || { echo "[FAIL] ${REPO} yok"; echo "0/1 kontrol gecti"; exit 1; }

# ---------------------------------------------------------------- Modul 1
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "1" ]]; then
  echo "--- Modul 1: envanter ve ad-hoc komutlar ---"

  kontrol "ansible kurulu" \
          "ansible bulunamadi - pipx install ansible" \
          -- ansible --version

  kontrol "ansible dizini var" \
          "${ANS} yok - Lab 1 adim 2" \
          -- test -d "${ANS}"

  kontrol "envanter dosyasi yazilmis" \
          "inventory.ini yok - Lab 1 adim 3" \
          -- test -f "${ANS}/inventory.ini"

  kontrol "ansible.cfg yazilmis" \
          "ansible.cfg yok - Lab 1 adim 4" \
          -- test -f "${ANS}/ansible.cfg"

  # Envanter gercekten iki hedef uretiyor mu (dosyada arama degil, ansible'a sor)
  TOPLAM=$((TOPLAM + 1))
  HOSTLAR="$(ans ansible-inventory --list 2>/dev/null | python3 -c "
import sys, json
try: d = json.load(sys.stdin)
except Exception: print(''); raise SystemExit
print(' '.join(sorted((d.get('app') or {}).get('hosts') or [])))" 2>/dev/null)"
  if [[ "${HOSTLAR}" == "app1 app2" ]]; then
    pass "envanterde app grubu iki hedefle tanimli"
  else
    fail "app grubunda 'app1 app2' bekleniyordu, bulunan: '${HOSTLAR:-bos}'"
  fi

  # Hedefler gercekten erisilebilir mi
  kontrol "iki hedefe de SSH ile baglanilabiliyor" \
          "ansible app -m ping basarisiz - hedefler ayakta mi, anahtar dogru mu" \
          -- ans ansible app -m ping

  # Ad-hoc komut calisiyor mu
  kontrol "ad-hoc komut calistirilabiliyor" \
          "ansible app -m command calismadi" \
          -- ans ansible app -m command -a 'true'

  kontrol "yetki yukseltme calisiyor" \
          "--become ile root olunamiyor - sudo yapilandirmasi" \
          -- ans ansible app -m command -a 'id -u' --become

  kontrol "ansible dizini git'e eklenmis" \
          "ansible/ commit edilmemis" \
          -- git -C "${REPO}" ls-files --error-unmatch ansible/inventory.ini
fi

# ---------------------------------------------------------------- Modul 2
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "2" ]]; then
  echo "--- Modul 2: playbook ve idempotency ---"

  TOPLAM=$((TOPLAM + 1))
  PB="$(ls "${ANS}"/hazirlik.yml "${ANS}"/site.yml 2>/dev/null | head -1)"
  if [[ -n "${PB}" ]]; then pass "playbook yazilmis ($(basename "${PB}"))"
  else fail "hazirlik.yml yok - Lab 2 adim 1"; fi

  if [[ -n "${PB}" ]]; then
    kontrol "playbook sozdizimi gecerli" \
            "ansible-playbook --syntax-check basarisiz" \
            -- ans ansible-playbook "$(basename "${PB}")" --syntax-check

    # Salt okunur gorevlerde check_mode: false var mi -> --check calisiyor mu
    kontrol "--check modu hatasiz calisiyor" \
            "--check patliyor - salt okunur command gorevlerine check_mode: false ekleyin" \
            -- ans ansible-playbook "$(basename "${PB}")" --check

    # Asil kanit: iki kez calistir, ikincisinde changed=0 olmali
    TOPLAM=$((TOPLAM + 1))
    ans ansible-playbook "$(basename "${PB}")" >/dev/null 2>&1
    CIKTI="$(ans ansible-playbook "$(basename "${PB}")" 2>/dev/null)"
    DEGISEN="$(printf '%s' "${CIKTI}" | grep -oE 'changed=[0-9]+' | grep -oE '[0-9]+' | paste -sd+ - | bc 2>/dev/null)"
    if [[ "${DEGISEN}" == "0" ]]; then
      pass "playbook idempotent (ikinci calistirmada changed=0)"
    else
      fail "ikinci calistirmada changed=${DEGISEN:-?} - command/shell yerine modul kullanin"
    fi

    kontrol "kullanici ve dizinler hedefte olustu" \
            "/opt/ctech dizini hedefte yok" \
            -- ans ansible app -m stat -a 'path=/opt/ctech' --become
  else
    TOPLAM=$((TOPLAM + 4))
    fail "playbook olmadan idempotency kontrolu yapilamaz"
    fail "playbook olmadan --check kontrolu yapilamaz"
    fail "playbook olmadan sozdizimi kontrolu yapilamaz"
    fail "playbook olmadan hedef kontrolu yapilamaz"
  fi

  kontrol "playbook git'e eklenmis" \
          "playbook commit edilmemis" \
          -- bash -c "git -C '${REPO}' ls-files ansible/ | grep -qE 'hazirlik.yml|site.yml'"
fi

# ---------------------------------------------------------------- Modul 3
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "3" ]]; then
  echo "--- Modul 3: role, vault ve kademeli dagitim ---"

  kontrol "role iskeleti kurulmus" \
          "roles/ctech_app/tasks/main.yml yok - Lab 3 adim 1" \
          -- test -f "${ANS}/roles/ctech_app/tasks/main.yml"

  kontrol "varsayilanlar defaults/ icinde" \
          "roles/ctech_app/defaults/main.yml yok - ezilebilir olmali" \
          -- test -f "${ANS}/roles/ctech_app/defaults/main.yml"

  kontrol "sablonlar yazilmis" \
          "api.env.j2 ve ctech-api.service.j2 eksik" \
          -- bash -c "test -f '${ANS}/roles/ctech_app/templates/api.env.j2' -a -f '${ANS}/roles/ctech_app/templates/ctech-api.service.j2'"

  kontrol "handler tanimli" \
          "handlers/main.yml yok - yeniden baslatma handler ile yapilmali" \
          -- test -f "${ANS}/roles/ctech_app/handlers/main.yml"

  # Vault: dosya gercekten sifreli mi
  TOPLAM=$((TOPLAM + 1))
  VDOSYA="$(ls "${ANS}"/group_vars/app/vault.yml "${ANS}"/group_vars/app/*vault*.yml 2>/dev/null | head -1)"
  if [[ -n "${VDOSYA}" ]] && head -1 "${VDOSYA}" | grep -q '^\$ANSIBLE_VAULT'; then
    pass "sirlar Ansible Vault ile sifrelenmis"
  else
    fail "group_vars/app/vault.yml yok ya da sifreli degil - Lab 3 adim 4"
  fi

  kontrol "vault parolasi git'e girmemis" \
          "GUVENLIK: .vault-pass depoda! .gitignore'a ekleyip 'git rm --cached' yapin" \
          -- bash -c "! git -C '${REPO}' ls-files | grep -q 'vault-pass'"

  kontrol "yayin paketi git'e girmemis" \
          "artifact/ depoda - .gitignore'a ekleyin" \
          -- bash -c "! git -C '${REPO}' ls-files | grep -q 'ansible/artifact/'"

  kontrol "sifreli deger cozulebiliyor" \
          "vault parolasi ansible.cfg icinde tanimli degil ya da yanlis" \
          -- ans ansible app1 -m debug -a 'var=ctech_db_password'

  # serial gercekten tanimli mi
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${ANS}/site.yml" ]] && python3 -c "
import yaml, sys
d = yaml.safe_load(open('${ANS}/site.yml'))
sys.exit(0 if d and d[0].get('serial') else 1)" 2>/dev/null; then
    pass "kademeli dagitim tanimli (serial)"
  else
    fail "site.yml icinde serial yok - Lab 3 adim 12"
  fi

  # Asil kanit: servis hedefte gercekten calisiyor mu
  kontrol "ctech-api servisi iki hedefte de calisiyor" \
          "servis ayakta degil - journalctl -u ctech-api -n 30" \
          -- ans ansible app -m command -a 'systemctl is-active ctech-api' --become

  kontrol "uygulama saglik kontrolune 200 donuyor" \
          "http://127.0.0.1:3000/health cevap vermiyor" \
          -- ans ansible app -m uri -a 'url=http://127.0.0.1:3000/health'

  kontrol "current symlink'i bir yayin dizinini gosteriyor" \
          "/opt/ctech/current yok - symlink ile surum gecisi kurulmamis" \
          -- ans ansible app -m stat -a 'path=/opt/ctech/current' --become
fi

# ---------------------------------------------------------------- Modul 4
if [[ "${MODUL}" == "hepsi" || "${MODUL}" == "4" ]]; then
  echo "--- Modul 4: on kontrol, duman testi ve pipeline ---"

  # pre_tasks ve pre etiketi
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${ANS}/site.yml" ]] && python3 -c "
import yaml, sys
d = yaml.safe_load(open('${ANS}/site.yml'))
pre = (d[0].get('pre_tasks') or []) if d else []
sys.exit(0 if len(pre) >= 3 else 1)" 2>/dev/null; then
    pass "on kontrol blogu yazilmis (en az 3 kontrol)"
  else
    fail "site.yml icinde pre_tasks yok ya da 3'ten az - Lab 4 adim 1"
  fi

  # On kontrol --check modunda gercekten calisiyor mu (check_mode: false var mi)
  kontrol "on kontrol --check modunda hatasiz calisiyor" \
          "--tags pre --check patliyor - salt okunur gorevlere check_mode: false ekleyin" \
          -- ans ansible-playbook site.yml -e ctech_release=dogrulama --tags pre --check

  # On kontrol sessizce atlamiyor mu: gercekten gorev calistirmali
  TOPLAM=$((TOPLAM + 1))
  PRECIKTI="$(ans ansible-playbook site.yml -e ctech_release=dogrulama --tags pre --check 2>/dev/null)"
  ATLANAN="$(printf '%s' "${PRECIKTI}" | grep -cE '^skipping: ' || true)"
  CALISAN="$(printf '%s' "${PRECIKTI}" | grep -cE '^ok: ' || true)"
  if [[ "${CALISAN}" -ge 6 && "${ATLANAN}" -eq 0 ]]; then
    pass "on kontroldeki gorevler --check modunda gercekten calisiyor (${CALISAN} ok, 0 atlanan)"
  else
    fail "on kontrol --check modunda gercekten calismiyor (${CALISAN} ok, ${ATLANAN} atlanan; en az 6 ok ve 0 atlanan bekleniyor) - salt okunur gorevlere check_mode: false ekleyin"
  fi

  # block/rescue ile geri alma
  TOPLAM=$((TOPLAM + 1))
  TASKS="${ANS}/roles/ctech_app/tasks/main.yml"
  if [[ -f "${TASKS}" ]] && python3 -c "
import yaml, sys
d = yaml.safe_load(open('${TASKS}')) or []
sys.exit(0 if any(t.get('block') and t.get('rescue') for t in d) else 1)" 2>/dev/null; then
    pass "block/rescue ile otomatik geri alma tanimli"
  else
    fail "role icinde block/rescue yok - Lab 4 adim 4"
  fi

  # Duman testi is akisini sinamali, sadece /health degil
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${TASKS}" ]] && grep -q '/api/products' "${TASKS}"; then
    pass "duman testi is akisini siniyor (/api/products)"
  else
    fail "duman testi yalnizca /health bakiyor - bozuk sorgu yakalanamaz, Lab 4 adim 4"
  fi

  # Geri alma icin onceki surum block'tan ONCE okunmali
  TOPLAM=$((TOPLAM + 1))
  if [[ -f "${TASKS}" ]] && python3 -c "
import yaml, sys
d = yaml.safe_load(open('${TASKS}')) or []
for t in d:
    if t.get('block'):
        sys.exit(1)                      # block'a once geldik, stat yok
    if 'set_fact' in t or 'ansible.builtin.set_fact' in t:
        sys.exit(0)                      # onceki surum block'tan once kaydedilmis
sys.exit(1)" 2>/dev/null; then
    pass "onceki surum dagitimdan once kaydediliyor"
  else
    fail "onceki surum block icinde okunuyor - symlink degistikten sonra eski deger kaybolur"
  fi

  kontrol "CI envanteri yazilmis" \
          "inventory-ci.ini yok - Lab 4 adim 6" \
          -- test -f "${ANS}/inventory-ci.ini"

  # CI envanteri gercekten farkli olmali
  kontrol "CI envanteri container adlarini kullaniyor" \
          "inventory-ci.ini 127.0.0.1 kullaniyor - job container'i oradan erisemez" \
          -- bash -c "grep -q 'ctech-app1' '${ANS}/inventory-ci.ini' && ! grep -q '127.0.0.1' '${ANS}/inventory-ci.ini'"

  kontrol "pipeline'da deploy asamasi var" \
          "stages listesinde 'deploy' yok" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert 'deploy' in (d.get('stages') or [])
"

  kontrol "deploy job'i tanimli" \
          "deploy job'i yok - Lab 4 adim 8" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
assert any(k.startswith('deploy') and isinstance(v, dict) and v.get('stage') == 'deploy'
           for k, v in d.items())
"

  kontrol "deploy job'i on kontrol calistiriyor" \
          "deploy job'inda --tags pre --check yok - dagitim korumasiz" \
          -- bash -c "grep -q -- '--tags pre' '${CI}' && grep -q -- '--check' '${CI}'"

  kontrol "deploy job'i vault parolasini kullaniyor" \
          "deploy job'inda vault parolasi yok - sifreli degerler cozulemez" \
          -- grep -qi 'vault' "${CI}"

  kontrol "deploy yalnizca ana dalda calisiyor" \
          "deploy job'inda dal kisiti yok - her daldan uretime cikilabilir" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
j = next(v for k, v in d.items() if k.startswith('deploy') and isinstance(v, dict) and v.get('stage') == 'deploy')
assert any('DEFAULT_BRANCH' in str(r) or 'main' in str(r) for r in (j.get('rules') or []))
"

  kontrol "sirlar job sonunda temizleniyor" \
          "after_script yok - anahtar ve vault parolasi container'da kaliyor" \
          -- python3 -c "
import yaml
d = yaml.safe_load(open('${CI}'))
j = next(v for k, v in d.items() if k.startswith('deploy') and isinstance(v, dict) and v.get('stage') == 'deploy')
assert j.get('after_script')
"
fi

echo
echo "${GECEN}/${TOPLAM} kontrol gecti"
[[ "${GECEN}" -eq "${TOPLAM}" ]] || exit 1
