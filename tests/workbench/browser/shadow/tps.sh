for p in "$@"; do echo "== $p"; W=${W:-1500} bash /tmp/w/shd/tp.sh $p "" ${N:-8} | cut -c1-${C:-200}; done
