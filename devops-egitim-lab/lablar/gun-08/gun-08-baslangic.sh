#!/usr/bin/env bash
# Gun 8 baslangic durumu. Ortak betigi cagirir.
# Kullanim: KATILIMCI=katilimci01 ./gun-08-baslangic.sh [--repo ~/ctech-store] [--zorla]
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gun-baslangic.sh" --gun 8 "$@"
