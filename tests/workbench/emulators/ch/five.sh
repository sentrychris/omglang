for k in g a c p x; do echo $k; done | xargs -P4 -I{} bash -c 'mkdir -p d_{}; cd d_{}; ../gen '$1' 1500 {} ../t.{} >/dev/null 2>&1; echo "== {} $(../cmp ../t.{} 0)"'
