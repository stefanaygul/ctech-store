#!/bin/sh
# Demo CronJob: eski kayit temizligi taklidi.
set -eu
OLDER="${1:---older-than=30d}"
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) temizlik basladi ($OLDER)"
sleep 1
echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) temizlik bitti: 0 kayit silindi (demo)"
