#!/bin/sh
# Demo Job: "veritabani migration" taklidi. Basarisiz deneme icin FAIL=1 verin.
set -eu
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) migration basladi (surum=${SURUM:-?})"
if [ "${FAIL:-0}" = "1" ]; then
  echo "HATA: migration basarisiz (bilincli demo)"
  exit 1
fi
sleep 2
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) migration tamam: sutun eklendi (ornek)"
