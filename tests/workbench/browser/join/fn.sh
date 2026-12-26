# fn.sh FILE name... : print these top-level procs
f=$1; shift
for n in "$@"; do awk -v n="$n" '$0 ~ "^(proc|class) "n"[( {]" {p=1} p{print FNR": "$0} p&&/^}/{exit}' $f; done
