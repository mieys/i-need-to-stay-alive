cd "$(dirname "$0")"
for k in ${1:-A B C}; do for c in ${2:-5}; do powershell -ExecutionPolicy Bypass -File cek.ps1 -Kinds $k -Kar $c 2>&1 | tail -4 & done; done; wait
