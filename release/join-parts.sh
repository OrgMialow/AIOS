#!/bin/sh
# AIOS 2.1 GitHub 分卷拼接脚本（Linux / macOS）
set -e
cd "$(dirname "$0")"
OUT=AIOS-2.1-USB-Pack.zip
EXPECTED=722ff22086103cee3f4b2a5ced62ddf8d8ed61eb4d6ad2df4d06fd9a71c762f9
for i in 0 1 2 3 4 5; do
  [ -f "AIOS-2.1-USB-Pack.zip.part$i" ] || { echo "Missing part$i" >&2; exit 1; }
done
cat AIOS-2.1-USB-Pack.zip.part0 AIOS-2.1-USB-Pack.zip.part1 AIOS-2.1-USB-Pack.zip.part2 \
    AIOS-2.1-USB-Pack.zip.part3 AIOS-2.1-USB-Pack.zip.part4 AIOS-2.1-USB-Pack.zip.part5 > "$OUT"
ACTUAL=$(sha256sum "$OUT" | awk '{print $1}')
echo "SHA-256: $ACTUAL"
if [ "$ACTUAL" = "$EXPECTED" ]; then
  echo "OK: checksum verified."
else
  echo "ERROR: checksum mismatch." >&2
  exit 1
fi
