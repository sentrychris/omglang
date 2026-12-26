# wd.sh COMMIT FILE: what the commit puts into FILE, words only, with a little around
git diff --word-diff=porcelain -U0 $1^ $1 -- "$2" | awk '/^[+-]/{print} /^ /{l=length($0); if(l>140) print substr($0,1,60) " ... " substr($0,l-70); else print} /^~/{print "~"}' | cut -c1-900
