#!/usr/bin/env bash
# Gun 5 baslangic durumu. Ortak betigi cagirir.
# Kullanim: KATILIMCI=katilimci01 ./gun-05-baslangic.sh [--repo ~/ctech-store] [--zorla]
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gun-baslangic.sh" --gun 5 "$@"
