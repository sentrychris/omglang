# edit: ed, the editor of lines. The answers are those of GNU's ed 1.20.
e() { local file="$1"; shift; printf '> %s\n' "$*"; printf '%s\n' "$@" | ed $flags "$file"; echo "= $?"; }
flags=
fresh() { printf 'one\ntwo\nthree\nfour\nfive\n' > text; }
fresh
echo "-- look"
e text ,p q; e text ,n 2 . '$' = .= '1;+2p' q; e text ,l 3l q; e text 2z2 q; e text '/ee/p' '//' '?o?' '??' q
e text '2ka' "'ap" "'a,\$p" "'bp" h q
e text +2p -p '3--p' '^^p' '1,3p' ';p' '2,1p' h 9p h q
echo "-- change"
e text a new . 1i first . 3c third again . ,p w q; cat text; fresh
e text 2,3d ,p u ,p u ,p Q
e text 1m3 ,p 4,5m0 ,p 1,2t. ,p Q
e text 1,3j ,p Q; e text '1,2w other' 'r other' ,p 'e other' ,p Q; cat other
e text 2,3y 5x ,p '0x' ,p Q
echo "-- replace"
e text 's/e/E/p' ',s/o/0/' ,p ',s/e/E/g' ,p '1s/n/&&/' p '2s/\(t\)\(.\)/\2\1/' p Q
e text '1s/x/y/' h ',s/e/E/2' ,p 's//-/g' p '4s/o/a\' 'b/' ,p Q
e text ',s/[aeiou]/<&>/gn' Q; e text '1s/o/\&/p' '1s,\&,o,p' Q; e text '2s/t/T/' '3s' 4s ,p Q
echo "-- all that match"
e text g/e/p 'v/e/p' 'g/o/s/o/0/\' 'p' ,p Q; e text 'g/t/m0' ,p 'g/./t.' = Q; e text 'g/o/a\' 'after\' . ,p Q
e text 'g/x/p' g/two/d ,p u ,p Q; e text 'G/e/' p '' '&' ,p Q
echo "-- files"
e text f 'f other' f q; e nothing a x . w q; cat nothing; rm nothing; e nothing h 'w' q
e text '2w !cat' '!echo said' 'r !echo from a command' ,p q q; e text '1,2W more' q; cat more
e text d q h q; e text d Q; e text d wq; cat text; fresh
printf 'no end' > open; e open ,p a more . w q; od -c open | tail -n 3
flags=-s; e text ,p q; e text z h; flags=-p:; e text p q; flags=
e text H 9 x Q; e text P p P q; e /no/such/file h q
printf ',p\nq' | ed -s text; printf 'p\n' | ed -s text; echo "= $?"; printf 'd\n' | ed -s text; echo "= $?"
