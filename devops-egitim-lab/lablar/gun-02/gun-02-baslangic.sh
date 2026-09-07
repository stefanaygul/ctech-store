#!/usr/bin/env bash
# Gun 2 baslangic durumu. Ortak betigi cagirir.
# Kullanim: KATILIMCI=katilimci01 ./gun-02-baslangic.sh [--repo ~/ctech-store] [--zorla]
exec "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)/gun-baslangic.sh" --gun 2 "$@"
