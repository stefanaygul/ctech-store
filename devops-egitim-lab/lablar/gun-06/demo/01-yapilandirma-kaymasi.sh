#!/usr/bin/env bash
# Gun 6 Modul 1 demosu: yapilandirma kaymasi (configuration drift).
#
# Iki sunucu ayni imajdan uretildi, yani ozdes olmalilar. Aradan gecen
# zamanda birine elle mudahale edildi. Kimse not almadi.
# Bu betik kaymanin nasil olustugunu ve elle bakarak neden fark
# edilemedigini gosterir.
set -euo pipefail

SSH="ssh -q -i ${HOME}/.ssh/ctech_lab -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null"
baslik() { printf '\n\033[1m=== %s ===\033[0m\n' "$1"; }
uzak()   { $SSH -p "$1" deploy@127.0.0.1 "$2"; }

# Demo tekrar tekrar calistirilabilsin diye onceki izleri sil.
uzak 2201 "sudo sed -i '/nofile 65536/d' /etc/security/limits.conf; sudo rm -f /etc/sysctl.d/99-elle.conf" >/dev/null 2>&1 || true

baslik "1. Iki sunucu da ayni imajdan uretildi"
for p in 2201 2202; do
  printf '  %s -> ' "$(uzak $p hostname)"
  uzak $p 'grep -c . /etc/security/limits.conf'
done
echo "  Ayni satir sayisi. Su an ozdesler."

baslik "2. Bir gece, bir olay sirasinda app1'e elle mudahale"
echo "  'Dosya limiti yetmiyor, hemen aciyorum' diyen biri:"
uzak 2201 "echo '* soft nofile 65536' | sudo tee -a /etc/security/limits.conf >/dev/null"
uzak 2201 "echo 'net.core.somaxconn = 4096' | sudo tee /etc/sysctl.d/99-elle.conf >/dev/null"
echo "  Bir satir eklendi, bir dosya birakildi. Ticket yok, commit yok."

baslik "3. Alti ay sonra: sunucular hala ozdes mi"
for p in 2201 2202; do
  printf '  %s limits.conf satir sayisi: ' "$(uzak $p hostname)"
  uzak $p 'grep -c . /etc/security/limits.conf'
done
echo
echo "  Fark var. Ama bunu gormek icin iki sunucuya da baglanip"
echo "  DOGRU dosyaya bakmayi bilmek gerekiyordu. Uc yuz sunucuda"
echo "  ve yuz dosyada bu yontem calismaz."

baslik "4. Ansible ile: tek komut, butun envanter"
ANSIBLE_DIZIN="${ANSIBLE_DIZIN:-${HOME}/ctech-store/ansible}"
echo "  cd ${ANSIBLE_DIZIN}"
echo "  ansible app -m command -a 'grep -c . /etc/security/limits.conf'"
echo
if [[ -f "${ANSIBLE_DIZIN}/inventory.ini" ]]; then
  ( cd "${ANSIBLE_DIZIN}" && ansible app -m command \
      -a 'grep -c . /etc/security/limits.conf' 2>&1 ) \
    | awk '/^app[0-9]+ \|/ { printf "  %-6s ", $1 } /^[0-9]+$/ { print $1 " satir" }'
else
  echo "  (envanter henuz yazilmadi - Lab 1 adim 2'de yazacaksiniz)"
fi

baslik "5. Cikarim"
cat <<'EOF'
  Kayma kacinilmazdir. Sorun kaymanin olusmasi degil, GORULMEMESI.

  Elle yonetimde:  istenen durum kimsenin kafasinda, gercek durum sunucuda.
  IaC'de:          istenen durum git'te, gercek durum sunucuda,
                   aradaki fark tek komutla raporlanabilir.

  Ansible'in "agentless" olmasi burada onemli: sunuculara onceden bir sey
  kurmadiniz, yalnizca SSH ve Python var. Ilk gun devraldiginiz bir
  sunucu parkinda da aynen calisir.
EOF
