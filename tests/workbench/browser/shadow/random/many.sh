# many.sh FROM TO [LINES]: random pages, three at a time
seq $1 $2 | xargs -P 3 -I{} bash /tmp/w/shd/r/one.sh {} $3 2>/dev/null | grep -v "^[0-9]*: 0 of"
echo done
