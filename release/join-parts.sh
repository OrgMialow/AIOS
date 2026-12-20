#!/bin/sh
# AIOS 2.2 GitHub 分卷拼接脚本（Linux / macOS）
set -e
cd "$(dirname "$0")"
OUT=AIOS-2.2-USB-Pack.zip
EXPECTED=75f9a91dbeae20302547517d49705e12994e208f2de7aa3acf6a29929c7eb218
for i in 0 1 2 3 4 5; do
  [ -f "AIOS-2.2-USB-Pack.zip.part$i" ] || { echo "Missing part$i" >&2; exit 1; }
done
cat AIOS-2.2-USB-Pack.zip.part0 AIOS-2.2-USB-Pack.zip.part1 AIOS-2.2-USB-Pack.zip.part2 \
    AIOS-2.2-USB-Pack.zip.part3 AIOS-2.2-USB-Pack.zip.part4 AIOS-2.2-USB-Pack.zip.part5 > "$OUT"
ACTUAL=$(sha256sum "$OUT" | awk '{print $1}')
echo "SHA-256: $ACTUAL"
if [ "$ACTUAL" = "$EXPECTED" ]; then
  echo "OK: checksum verified."
else
  echo "ERROR: checksum mismatch." >&2
  exit 1
fi
