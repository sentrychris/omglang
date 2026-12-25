# pages: fmt, pr, column and csplit, which set, print and cut texts. The
# answers of column are those of Debian's bsdextrautils 2.39.
t() { printf '%s\n' "\$ $*"; "$@"; echo "= $?"; }
printf 'A paragraph whose lines are\nof very different length, some of them rather long and some not.\n\n  Another one,\n  that is indented.  It ends here.\n' > prose
printf '    first line of it\nand the others at the left, as many\nauthors do\n' > crown
printf '# a remark that goes over\n# more than one line of this file, in fact\nname = value\n' > remarks
seq -f 'line %g' 1 40 > lines
echo "-- fmt"
t fmt prose
t fmt -w 30 prose
t fmt -w 30 -g 20 prose
t fmt -30 prose
t fmt -s -w 40 prose
t fmt -u prose
t fmt -c -w 40 crown
t fmt -t -w 40 crown
t fmt -w 40 crown
t fmt -p '#' -w 24 remarks
printf 'one two\tthree    four.  Five\n\n\n six\n' | t fmt -w 12
t fmt -w x prose
t fmt nothing prose
echo "-- pr"
t pr -D WHEN -l 20 lines
t pr -D WHEN -l 20 +2:2 lines
t pr -D WHEN -h "A heading" -l 16 +6 lines
t pr -t -3 lines
t pr -t -3 -a -w 40 lines
t pr -t -4 -s: lines
t pr -t -2 -S' | ' -l 10 lines
t pr -t -n -l 8 crown
t pr -t -n:3 -N 98 crown
t pr -t -m prose crown remarks
t pr -t -m -J crown remarks
t pr -t -d -o 4 crown
t pr -t -W 20 prose
printf 'a\tb\nabcd\te\n' | t pr -t -e4
printf 'a       b\n' | t pr -t -i
printf 'one\ntwo\fthree\n\f\ffour\n' > fed
t pr -t fed
t pr -T fed
t pr -D WHEN -l 14 fed
t pr -D WHEN -l 14 -F fed
printf 'bell \a and \001\n' | t pr -t -c
printf 'bell \a and \001\n' | t pr -t -v
t pr -m -3 lines
t pr -t +0 crown
t pr -t +2:1 crown
t pr -t nothing crown
echo "-- column"
printf 'name size kind\nreadme 120 text\nphoto 48213 picture\n' > table
t column -t table
t column -t -o ' | ' table
t column -t -R 2 table
t column -t -s ' ' -N A,B,C table
t column -t -N A,B,C -H B table
t column -t -N A,B,C -O C,A table
t column -t -N NAME,SIZE,KIND -d table
printf 'a:b::c\n1::2:3\n' | t column -t -s:
printf 'a:b::c\n1::2:3\n' | t column -s: -t -n sheet -J -N w,x,y,z
t column -c 40 lines
t column -c 40 -x lines
printf 'one\n\ntwo\n' | t column -c 20
echo "-- csplit"
pieces() { for f in "$@"; do echo "[$f]"; cat "$f"; done; rm -f "$@"; }
seq 14 > numbers
t csplit numbers 5 9; pieces xx*
t csplit numbers /4/ /8/; pieces xx*
t csplit -s numbers /4/+1 '%8%' /1/; pieces xx*
t csplit -f part -n 3 numbers 4 '{2}'; pieces part*
t csplit -b '%02x.txt' numbers 7; pieces xx*
printf 'a\n--\nb\nc\n--\nd\n' > parted
t csplit -z parted '/^--$/' '{*}'; pieces xx*
t csplit --suppress-matched parted '/^--$/' '{*}'; pieces xx*
t csplit numbers 20; ls
t csplit -k numbers 3 20; pieces xx*
t csplit numbers 5 3; ls
t csplit numbers /nothing/; ls
t csplit nothing 3
cat numbers | t csplit - 12; pieces xx*
