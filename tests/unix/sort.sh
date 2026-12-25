# sort
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
i() { printf '%s\n' "\$ sort $*"; sort "$@"; echo "= $?"; }
printf 'pear 3\nApple 10\nfig 2\napple 9\nBanana 2\nfig 2\n\n  date 5\nfig 11' > fruit
printf '10\n9\n-3\n2.5\n2.50\n+4\nabc\n\n1e2\n0x10\n-0\n 7\n1,000\n' > numbers
printf '1K\n2M\n900\n1.5K\n3G\n-1K\n1k\n0\n1T\n' > sizes
printf 'a-1.10\na-1.9\na-1.9.tar.gz\na-1.10.tar.gz\n.a\n.\n..\n\na1b\na01b\na1~\na1\na\na0\nb.txt\nb.txt~\n' > versions
printf 'b:2:x\na:10:y\nc:2:a\na:1:z\nb:10:a\n' > table
printf 'MAR\njan\n foo\nDec\nfeb 2\nfeb 1\n' > months
printf 'inf\n1e3\n-1E2\nnan\n0x10\n1e-3\n.5\nabc\n-inf\n' > floats

i fruit
i -r fruit
i -f fruit
i -u fruit
i -fu fruit
i -b fruit
i -d fruit
i -s -f fruit
i -k 2 fruit
i -k 2n fruit
i -k 2,2nr -k 1,1 fruit
i -k 2nr -k 1f fruit
i -s -k 2,2n fruit
i -n numbers
i -g numbers
i -g floats
i -nr numbers
i -nu numbers
i -h sizes
i -hr sizes
i -V versions
i -rV versions
i -M months
i -t : -k 2 table
i -t : -k 2n table
i -t : -k 2,2n -k 3 table
i -t : -k 1.1,1.1r -k 2,2n table
i -t : -k 3,1 table
i -t : -k 2.2 table
i -u -t : -k 1,1 table
i -c fruit
i -c -t : -k 1,1 table
printf '1\n2\n2\n3\n' | t sort -c
printf '1\n2\n2\n3\n' | t sort -cu
i -C fruit
i -m numbers fruit
i fruit numbers -o out; cat out
i -o fruit fruit; cat fruit
printf 'b\0a\0c\0' | t sort -z | tr '\0' '\n'
printf 'h\303\251\nhz\nhe\n' | t sort
printf '\377\n\302\251\na\n' | t sort | od -c 2> /dev/null | head -n 0
i nofile
i -k 0 fruit
i -k 1x fruit
i -t ab fruit
i -n -M fruit
i -dn numbers
printf 'fruit\0table\0' | t sort --files0-from=- | head -n 3
i --parallel=2 -S 1M --sort=numeric numbers
i -R -u table | head -n 1
# more than fits into one block
for n in 1 2 3 4 5 6 7 8 9 10; do seq $n 7 9999; done > many
sort -n many > once
sort -n once | cmp - once && uniq once | wc -l
sort many | head -n 3
i -o no/such fruit
