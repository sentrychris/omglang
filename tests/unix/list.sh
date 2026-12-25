# ls: the orders, the ways to show names, and what stands before them.
t() { echo "\$ $*"; "$@"; echo "= $?"; }
mkdir d d/sub d/another
for n in a2 a10 a1 b.txt a.txt c.md long-name-of-a-file Zebra .hidden é 日本語 x; do echo $n > "d/$n"; done
head -c 5000 /dev/zero > d/large; ln -s sub d/tosub; ln -s nowhere d/gone; ln -s large d/tolarge; chmod 755 d/a1
mkdir e e/five; i=0; for n in four one three two five; do i=$((i + 1)); touch -d "2001-02-03 04:05:$((i + 10))" e/$n d/a$i; done
touch -d "2001-02-03 04:05:06" d/a1; touch -d 2001-02-04 d/a10 e/one; rm d/a[345]; export TABSIZE=0
echo "-- orders"
t ls d
for o in -S -v -X -r -Sr -vr --sort=size --sort=version --sort=extension; do echo "$o: "$(ls $o d); done
for o in -t -tr --sort=time -tS -St -Ut; do echo "$o: "$(ls $o e); done
echo "folders first:" $(ls --group-directories-first d) / $(ls -r --group-directories-first d)
[ "$(ls -U d | sort)" = "$(ls d | sort)" ] && echo same; ls -f d | sort | head -n 4
[ "$(ls -lu --time-style=+%s d/x | cut -d ' ' -f 6)" = "$(stat -c %X d/x)" ] && echo read
[ "$(ls -lc --time-style=+%s d/a1 | cut -d ' ' -f 6)" = "$(stat -c %Z d/a1)" ] && echo changed
[ "$(ls -c e)" = "$(ls -tc e)" ] && echo by time; ls -lc e | sed 's/.* //'; ls -l --time=ctime --time-style=+%Y d/a1 | grep -c 2001
[ "$(ls -tU e | sort)" = "$(ls e)" ] && echo any order
echo "-- ways to show"
for w in 80 40 20 5; do for o in -C -x -m; do echo "$o $w"; ls $o -w $w d; COLUMNS=$w ls $o -F d; done; done
t ls -m d/sub d/a1 d/a2
ls -C -w 0 d; ls -1 -C -w 30 d; ls -C -1 d | head -n 2; ls -l -1 d/a1 | wc -w; ls -1 -m d | tail -n 1; ls -l -m d | tail -n 1
t ls -F d
t ls -p d
printf x > "d/$(printf 'odd\033[31m\tname')"
ls -q d | grep odd; ls -N d | grep odd | od -c | head -n 2; rm d/odd*
echo "-- long"
u=$(id -un); g=$(id -gn)
long() { ls "$@" | sed "s/ $u  *$g / WHO /; s/^total .*/total/"; }
long -l --time-style=+ d | grep -v tosub | sed 's/  *[0-9]* WHO/ WHO/'
long -lF --time-style=+ d | grep -e '->'
long -lp --time-style=+ d | grep -e '->'
ls -l --time-style=long-iso d/a1 | grep -o '2001.*'; ls -l --time-style=full-iso d/a1 | grep -o '2001.*'; ls --full-time d/a1 | grep -o '2001.*'
ls -l --time-style=iso d/a1 | grep -o '2001.*'; ls -l --time-style='+%d.%m.%Y|%H' d/a1 | grep -o '03.*'; ls -l --time-style=nonsense d > /dev/null 2>&1; echo "$?"
ls -go d/a1 | wc -w; ls -g d/a1 | wc -w; ls -o d/a1 | wc -w
[ "$(ls -n d/a1 | tr -s ' ' | cut -d ' ' -f 3,4)" = "$(id -u) $(id -g)" ] && echo numbers
ls -l /dev/null | sed 's/ [A-Z][a-z][a-z] .*//'; ls -l /dev/null /dev/zero /dev/tty | cut -c 1-10
echo "-- links"
ls d/tosub; ls -d d/tosub; ls -F d/tosub; ls -l d/tosub | cut -c 1; ls -lH d/tosub | wc -l; ls -dH d/tosub -F; ls -dL d/tosub -p; ls -L d/gone; ls -LF d | grep to
ls -H d/gone; ls d/nothing; echo "$?"
echo "-- numbers and room"
[ "$(ls -i d/a1)" = "$(stat -c '%i %n' d/a1)" ] && echo number; ls -id d d/a1 | wc -w
ls -s d/large d/a1; ls -sh d/large d/sub -d; ls -sm d/large d/a1; ls -skC d/large d/a1; ls -ls d/large | cut -d ' ' -f 1; ls -s d | head -n 1; ls -l d | head -n 1; ls -lh d | head -n 1
[ "$(ls -im d/a1 d/a2)" = "$(stat -c %i d/a1) d/a1, $(stat -c %i d/a2) d/a2" ] && echo commas
echo "-- wrong"
ls --sort=nonsense d > /dev/null 2>&1 || echo no; ls --color=nonsense d > /dev/null 2>&1 || echo no; ls -y d > /dev/null 2>&1; echo "$?"
ls --color=never d | head -n 1; ls -- d/x
