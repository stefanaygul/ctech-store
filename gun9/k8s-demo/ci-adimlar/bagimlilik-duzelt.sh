#!/bin/sh
# Demo 8 adim 3'un devami: bulgulari kapatmak icin express'i guncelle (transitive paketler de yenilenir).
set -e
cd uygulama
npm install --package-lock-only --ignore-scripts express@4.22.3
cd ..
git diff --stat
echo "simdi: git commit -am 'bagimlilik: express 4.22.3 (4 HIGH bulgu kapandi)' && git push"
