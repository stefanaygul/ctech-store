#!/bin/sh
# Demo 2 icin BILINCLI BOZUK SURUM: /health 500 doner, surum 1.6.1.
# Uygulama repo kokunde calistirin, sonra commit+push edin. Geri almak: git revert HEAD
set -e
sed -i.bak "s|app.get('/health', (req, res) => res.json({ durum: 'ayakta' }));|app.get('/health', (req, res) => res.status(500).json({ durum: 'hata', sebep: 'bilincli bozuk surum (Demo 2)' }));|" uygulama/server.js
sed -i.bak 's/"version": "1.6.0"/"version": "1.6.1"/' uygulama/package.json
rm -f uygulama/server.js.bak uygulama/package.json.bak
git diff --stat
echo "simdi: git commit -am '1.6.1: health endpoint degisti' && git push"
