#!/bin/bash
# 18 pariahi uc koldan ayni anda ceker, temas sayfasi cikarir:  bash tools/fragman/pariahlar/hepsi.sh "1,7,14 10,5,8 11,18,12"
cd "$(dirname "$0")/../../.."
T=$(cygpath -m "$TEMP")/pariah_kare
mkdir -p "$T"
i=0
for g in ${1:-1,7,14,10,5,8 11,18,12,15,2,9 4,13,3,17,16,19}; do
  i=$((i+1))
  powershell -ExecutionPolicy Bypass -File tools/fragman/pariahlar/cek.ps1 -TimeoutSec 400 -Out "$T/kol$i" -Vars "PS_ONLY=$g" > "$T/kol$i.txt" 2>&1 &
  sleep 3
done
wait
for k in "$T"/kol*/[0-9][0-9]; do
  n=$(basename "$k"); rm -rf "$T/$n"; mv "$k" "$T/$n"
  python tools/fragman/pariahlar/temas.py "$T/$n" "$T/temas_$n.jpg" 18
done
grep -hE "KLIP|UYARI|ERROR|kapali=true| at: " "$T"/kol*.txt | grep -v camera_2d
