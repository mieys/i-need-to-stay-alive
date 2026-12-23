P=tools/proto_20261223/evcil_fok
for k in ${1:-A B C}; do powershell -ExecutionPolicy Bypass -File $P/cek.ps1 -Kinds $k -Dirs ${2:-sag} > "$TEMP/fok_log_$k.txt" 2>&1 & done; wait
grep -h "ERROR\|kod=\|takildi\|evcil_fok" "$TEMP"/fok_log_?.txt
! grep -q "ERROR\|takildi\|kod=[^0]" "$TEMP"/fok_log_?.txt
