import subprocess, os, sys, tempfile, shutil
P = r'''
BEGIN { print 1==1.0, "a"<"b", 10<9, "10"<"9", 1<"a" }
BEGIN { print -0, 0 * -1, 1/3, 100000, 1000000, 10000000, 123456789, 0.000001, 1e-7, 1e5, 1e6 "x", 1e300*1e10 }
BEGIN { print length(), length, length "x" }
{ print length, length($1), NF }
{ print $NF, $(NF-1) }
{ $1 = ""; print; print NF }
{ $7 = "z"; print; print NF }
{ NF = 2; print; $0 = $0; print NF }
{ $0 = "x y z"; print $2, NF }
{ $3 = ""; print NF; $0 = $0 ""; print NF }
/a/ { n++ } END { print n+0, n }
NR==2, NR==4
/b/,/d/ { print NR ": " $0 }
NR % 2
!/a/
END { print $0, NF, NR }
BEGIN { FS = "," } { print $1; print NF }
BEGIN { FS = "" } { print $1, NF }
BEGIN { FS = "a" } { print $1, $2 }
BEGIN { FS = "[ab]+" } { print $1 "|" $2 }
BEGIN { FS = "\t" } { print NF }
BEGIN { FS = "|" } { print NF }
BEGIN { FS = "\\|" } { print NF }
BEGIN { RS = "" } { print NR ": " $1 "-" $NF; print NF }
BEGIN { RS = ""; FS = "," } { print NR ": " $1 "-" $NF; print NF }
BEGIN { RS = "a" } { print NR ": [" $0 "]" }
BEGIN { RS = "[ab]+" } { print NR ": [" $0 "] [" RT "]" }
BEGIN { RS = "\n\n+" } { print NR ": [" $0 "] [" RT "]" }
BEGIN { ORS = "|"; OFS = "-" } { $1 = $1; print; print $1, $2 }
{ sub(/a/, "X"); print }
{ gsub(/a/, "[&]"); print }
{ gsub(/a/, "\\&"); print }
{ gsub(/a/, "\\\\&"); print }
{ gsub(/x*/, "-"); print }
{ gsub(/$/, "!"); print }
{ gsub(/^/, "!"); print }
{ n = gsub(/[aeiou]/, "", $2); print n, $0 }
{ print gensub(/(.)(.)/, "\\2\\1", "g") }
{ print gensub(/(.)(.)/, "<\\0>", 2) }
{ print gensub(/b/, "X", 1, $1) }
{ if (match($0, /b+/)) print RSTART, RLENGTH; else print "no", RSTART, RLENGTH }
{ if (match($0, /(a)(b)?/, m)) print m[0], m[1], m[2], m[1, "start"], (2 in m) }
{ n = split($0, a); for (i = n; i > 0; i--) printf "%s ", a[i]; print "" }
{ n = split($0, a, ""); print n, a[1], a[n] }
{ n = split($0, a, /a/, s); print n, a[1], s[1], length(s) }
{ n = split($0, a, " ", s); print n, "[" s[0] "]", "[" s[1] "]", "[" s[n] "]", length(s) }
BEGIN { n = split("", a); print n, length(a) }
BEGIN { print substr("hello", 0), substr("hello", -1, 3), substr("hello", 2), substr("hello", 1.5, 2), substr("hello", 2, 100), "[" substr("hello", 10) "]" }
BEGIN { print index("hello", "l"), index("hello", "z"), index("", "a"), index("abc", "") }
BEGIN { print toupper("abcéß"), tolower("ABCÉ"), length("é") }
BEGIN { printf "%d %i %5d|%-5d|%05d|%+d|% d\n", 3.9, -3.9, 42, 42, 42, 42, 42 }
BEGIN { printf "%o %x %X %#o %#x\n", 8, 255, 255, 8, 255 }
BEGIN { printf "%e %E %f %g %G\n", 12345.678, 12345.678, 12345.678, 12345.678, 0.00001234 }
BEGIN { printf "%s %10s|%-10s|%.2s\n", "abc", "abc", "abc", "abc" }
BEGIN { printf "%c%c%c\n", 65, "hello", 256 }
BEGIN { printf "%*d|%-*d|%.*f\n", 5, 42, 5, 42, 2, 3.14159 }
BEGIN { printf "%%|%5%|\n" }
BEGIN { printf "%s\n", 1e6; printf "%s\n", 0.1; printf "%s\n", 1e20; printf "%d\n", "0x1A"; printf "%d\n", "12abc" }
BEGIN { x = 5; x += 3; x -= 1; x *= 2; x /= 7; x ^= 3; x %= 5; print x }
BEGIN { x = 1; print x++ + ++x, x-- - --x, x }
BEGIN { print 2^3^2, -2^2, 2**3, !0, !1, !"a", !"" , - -3, 1 - -1 }
BEGIN { print 1 " " 2, 1+1 " " 2*3, "a" > "/dev/stdout" }
BEGIN { a = "x"; b = a++; print a, b }
BEGIN { a["x"] = 1; delete a["x"]; print length(a), ("x" in a) }
BEGIN { a[1,2] = 3; for (k in a) { split(k, p, SUBSEP); print p[1], p[2] }; print ((1,2) in a) }
BEGIN { a[1]; if (1 in a) print "yes"; if (!(2 in a)) print "no"; print length(a) }
BEGIN { a["01"] = 1; print (1 in a), ("01" in a); a[0.1+0.2] = 2; print (0.3 in a) }
function f(x) { x[1] = 5 } BEGIN { f(a); print a[1] }
function f(x, y) { y = x * 2; return y } BEGIN { print f(3), f(f(2)), y "" }
function fact(n) { return n <= 1 ? 1 : n * fact(n - 1) } BEGIN { print fact(10), fact(20), fact(25) }
function fib(n) { return n < 2 ? n : fib(n-1) + fib(n-2) } BEGIN { print fib(15) }
function g(a, i) { for (i in a) delete a[i] } BEGIN { a[1]; a[2]; g(a); print length(a) }
function f(a) { a["x"]++ ; return length(a) } BEGIN { print f(b), f(b), b["x"] }
function f() { return } BEGIN { x = f(); print "[" x "]", x + 0 }
function f(n) { if (n > 2) exit 3; print n; f(n+1) } BEGIN { f(0) } END { print "end" }
function f() { next } { if (NR == 2) f(); print }
BEGIN { while (i < 3) { i++; if (i == 2) continue; print i } }
BEGIN { do { i++; if (i == 4) break } while (1); print i }
BEGIN { for (;;) { if (++i > 5) break }; print i }
BEGIN { for (i = 0; i < 3; i++); print i }
BEGIN { if (1) print "a"; else print "b" }
BEGIN { if (0) print "a"; else if (1) print "c"; else print "b" }
BEGIN { if (0) { print "a" } else { print "b" } }
BEGIN { exit 3 } END { print "end" }
BEGIN { exit } END { print "end" }
{ exit 2 } END { print NR; exit }
BEGIN { getline; print "got " $0; getline x; print "x " x, NR } { print "main " $0 }
BEGIN { while (("echo a; echo b" | getline x) > 0) print "x" x; print NR }
BEGIN { "echo hi there" | getline; print $2, NR; close("echo hi there") }
BEGIN { while ((getline line < "f1") > 0) n++; print n, NR; print (getline line < "none") }
BEGIN { "date +%Y" | getline y; print (y > 2000) }
BEGIN { print "b\na" | "sort"; close("sort"); print "done" }
BEGIN { print "b\na" | "sort"; print "first" }
BEGIN { print "x" > "out1"; close("out1"); while ((getline l < "out1") > 0) print "r" l; print "y" >> "out1"; close("out1"); while ((getline l < "out1") > 0) print "r" l }
BEGIN { r = system("exit 3"); print r; system("echo hi"); print system("true") }
BEGIN { printf "a"; system("printf b"); print "c" }
BEGIN { print close("nothing") }
BEGIN { print "x" | "cat; exit 5"; print close("cat; exit 5") }
BEGIN { "exit 7" | getline; print close("exit 7") }
BEGIN { print length(ENVIRON["HOME"]) > 0 ? "f" : "g" }
BEGIN { print (length(ENVIRON["HOME"]) > 0) ? "f" : "g" }
BEGIN { print ARGC, ARGV[0], ARGV[1] }
BEGIN { ARGV[1] = ""; } { print FILENAME, FNR, NR }
{ print FILENAME, FNR, NR }
FNR == 2 { nextfile } { print FILENAME, $1 }
BEGIN { CONVFMT = "%.2g"; a = 3.14159; b = a ""; print b; OFMT = "%.3f"; print a, 17, 1e3, a "" }
BEGIN { OFMT = "%d"; print 3.7, 3.7 "" }
BEGIN { print substr("x", 1, 0) "|", 1 2, 1 -1, "a" -1, 2 " " -1 }
BEGIN { print 1,2 > "/dev/stderr" }
BEGIN { print "a\tb\\n\"q\"\/\052\x41" }
BEGIN { print "abc" ~ /b/, "abc" ~ "^b", "a.c" ~ "a\\.c", "abc" ~ /a\.c/, "a/c" ~ /a\/c/, "a/c" ~ "a/c" }
BEGIN { print "ab" ~ /^(a|b)+$/, "aab" ~ /^a{2}b$/, "a+b" ~ /a\+b/, "]" ~ /[]]/, "a]" ~ /[^]]]/, "/" ~ /[/]/ }
BEGIN { print "foo bar" ~ /\<bar\>/, "foobar" ~ /\<bar/, "foo" ~ /\yfoo\y/, "a b" ~ /a\sb/, "a_1" ~ /^\w+$/, "x" ~ /\Bx/ }
BEGIN { x = "A"; print x ~ /[[:upper:]]/, x ~ /[[:lower:][:digit:]]/, "\t" ~ /[[:blank:]]/ }
BEGIN { IGNORECASE = 1; print "ABC" ~ /b/, "ABC" == "abc", index("ABC", "b"), "ABC" ~ "[a-c]+$" }
BEGIN { print and(12, 10), or(12, 10), xor(12, 10), lshift(1, 4), rshift(256, 4), compl(0), and(7, 6, 5) }
BEGIN { print strtonum("0x1F"), strtonum("017"), strtonum("12"), strtonum("0x"), strtonum(" 0x1Fz"), strtonum(017), strtonum("-0x10"), strtonum("089") }
BEGIN { print int(3.9), int(-3.9), int("3abc"), int(""), sqrt(16), exp(0), log(1), sin(0), cos(0), atan2(0, -1) }
BEGIN { print exp(1), log(10), sin(1), cos(1), atan2(1, 2), sqrt(2), exp(710), exp(-800), log(0) }
BEGIN { print srand(5), srand(7), srand() ; x = rand(); print (x >= 0 && x < 1) }
BEGIN { srand(1); a = rand(); srand(1); b = rand(); print a == b, rand() != b }
BEGIN { print strftime("%Y-%m-%d %H:%M:%S", 0), strftime("%A %j %U %B", 86400 * 45), mktime("1970 01 02 00 00 00"), mktime("2024 02 30 25 61 61") }
BEGIN { print mktime("bad"), mktime("2024 1 1 1 1"), strftime("%c", 1e9), strftime("%x %X %p %Z", 1e9, 1) }
BEGIN { n = split("3 1 2", a); asort(a); for (i = 1; i <= n; i++) printf "%s ", a[i]; print "" }
BEGIN { a["z"]; a["b"]; a["m"]; n = asorti(a, b); for (i = 1; i <= n; i++) printf "%s ", b[i]; print length(a) }
BEGIN { a[3]="c"; a[1]="a"; a[10]="b"; PROCINFO["sorted_in"] = "@ind_num_asc"; for (k in a) printf "%s ", k; PROCINFO["sorted_in"] = "@ind_str_asc"; for (k in a) printf "%s ", k; PROCINFO["sorted_in"] = "@val_str_desc"; for (k in a) printf "%s ", k; print "" }
function cmp(i1, v1, i2, v2) { return v2 - v1 } BEGIN { a[1]=5; a[2]=9; a[3]=7; PROCINFO["sorted_in"] = "cmp"; for (k in a) printf "%s ", k; print "" }
BEGIN { a[1]="x"; a[2]=10; a[3]=9; a[4]="b"; a[5]="10"; n = asort(a, b, "@val_type_desc"); for (i = 1; i <= n; i++) printf "%s ", b[i]; print "" }
BEGIN { print typeof(x), typeof(1), typeof("a"), typeof(/a/), typeof(ENVIRON), typeof(a[1]), isarray(a), isarray(x) }
{ print typeof($1), typeof($3), typeof($9) }
BEGIN { a[1][2] = 3; a[1][3] = 4; a[2][1] = 5; for (i in a) for (j in a[i]) print i, j, a[i][j]; print length(a), length(a[1]), isarray(a[1]) }
BEGIN { switch (3) { case 1: print "one"; case 3: print "three"; case 4: print "four"; break; default: print "d" } }
BEGIN { switch ("abc") { case /^b/: print "b"; break; case /^a/: print "a"; break; default: print "d" } }
BEGIN { switch ("q") { case "a": print 1; break; default: print "d"; case "b": print 2 } }
BEGIN { FIELDWIDTHS = "2 1 3" } { print $1 "|" $2 "|" $3 "|" NF }
BEGIN { FPAT = "[^,]+|\"[^\"]+\"" } { print NF; for (i = 1; i <= NF; i++) print i, $i }
BEGIN { n = patsplit("a1b22c333", a, /[0-9]+/, s); print n, a[1], a[3], s[0], s[1], s[3] "|" }
{ a[$1] += NF } END { for (k in a) n += a[k]; print n }
{ s = s $1 } END { print s }
length > 5
length($0) > 5 { print NR }
$1 == "abc"
$2 > 5
$1 ~ "^a"
$1 ~ /^a/ && $2 !~ /b/
/a/ || /b/ { c++ } END { print c }
!($1 in seen) { seen[$1]; print }
!seen[$1]++
{ print NR, $0 > "out2" } END { close("out2"); while ((getline l < "out2") > 0) print l }
{ print; next; print "never" }
{ $2 = $2 + 1; print }
{ $(1) = $(2) $(3); print }
{ print $1, $2, $1 + $2, $1 * 2 }
{ print ($1 < $2), ($1 == $2), ($1 < 10), ($1 == "10") }
{ printf "%s-%d-%5.1f\n", $1, $2, $3 }
{ x = $1; $1 = "changed"; print x, $1 }
{ i = 1; $i++; print; print i }
{ i = 1; print $i++; print i }
{ print -$1, +$2, !$3 }
{ print $1^2, $NF-1, $NF -1, $(NF)-1 }
{ nr[NR] = $0 } END { for (i = NR; i; i--) print nr[i] }
{ for (i = NF; i > 0; i--) printf("%s%s", $i, i > 1 ? OFS : ORS) }
{ if (NF > 1) { t = $1; $1 = $2; $2 = t } } 1
1;1
BEGIN{printf"%s\n","a"}
BEGIN { print length("a" "b") ; print(1)(2) }
BEGIN { print (1)(2), (1, 2) in a }
BEGIN { print (1, 2) }
BEGIN { print(1, 2) > "/dev/stdout" }
BEGIN { print 1 in a, !(1 in a) }
BEGIN { x["a"]; print "a" in x ? "yes" : "no" }
BEGIN { print 1>2 }
BEGIN { print (1>2) ? "a" : "b" }
BEGIN { a = 1; b = 2; print a b, a" "b, a - b, a -b, a (-b) }
BEGIN { print 010, 0x10, "0x10" + 0, "010" + 0, "1e3" + 0, ".5" + 0, "+5" + 0, "5." + 0 }
BEGIN { print "inf" + 0, "nan" + 0, "infinity" + 0, "+inf" + 0, "-nan" + 0, "+nan" + 0, -log(0), log(-1) }
BEGIN { print 1e308 * 10, -1e308 * 10; printf "%d %f %s\n", 1e400, 1e400, 1e400 }
BEGIN { print 9007199254740993, 2^53 + 1, 1e15, 1e16, 1e17, 123456789012345678 }
BEGIN { print 0.1 + 0.2 == 0.3, 1e6 == 1000000, "1e6" == 1000000 }
{ print ($1 == 1), ($1 == "1"), ($1 "" == 1) }
BEGIN { print length(12345), length(1/3), substr(12345, 2, 3), index(12345, 34) }
BEGIN { print toupper(substr("abc", 1, 1)) substr("abc", 2) }
BEGIN { s = "aaa"; print gsub(/a/, "b", s), s; print sub(/x/, "y", s), s }
BEGIN { s = "hello world"; gsub(/o/, "0", s); gsub("l+", "L", s); print s }
BEGIN { s = "a.b.c"; gsub(".", "x", s); print s; s = "a.b.c"; gsub("\\.", "x", s); print s; s = "a.b.c"; gsub(/[.]/, "x", s); print s }
BEGIN { s = "path/to/file"; n = split(s, p, "/"); print p[n]; sub(/\/[^\/]*$/, "", s); print s }
BEGIN { s = "a\\b"; gsub(/\\/, "/", s); print s; s = "a/b"; gsub("/", "\\", s); print s; s="a/b"; gsub("/", "\\\\", s); print s }
BEGIN { s = "aXbX"; gsub("X", "\\\\\\&", s); print s; s = "abc"; gsub("b*", "-", s); print s; s = "abc"; gsub("", "-", s); print s }
BEGIN { $0 = "a b c"; print NF; $5 = "e"; print; print NF; NF = 3; print; $2 = ""; print; print NF }
BEGIN { $3 = "x"; print; print NF, length($0) }
BEGIN { $0 = "  lead  trail  "; print NF, "[" $1 "]"; $1 = $1; print "[" $0 "]" }
BEGIN { OFS = "-"; $0 = "a b c"; print $0; $1 = $1; print $0; NF = NF; print }
BEGIN { OFS = "-"; $0 = "a b c"; NF = 2; OFS = "+"; print $0 }
BEGIN { FS = ":"; $0 = "a:b c"; print $1; FS = " "; print $2; $0 = $0; print $2 }
{ FS = ":"; print $1 }
END { while ((getline line) > 0) print "more"; print NR }
BEGIN { while (getline) n++; print n, NR }
BEGIN { while ((getline line) > 0) n++; print n, NR, $0 }
NR == 1 { getline; print "after", $0, NR }
NR == 1 { getline x; print "x", x, $0, NR, FNR }
{ while (/a/) { sub(/a/, "b"); n++ } } END { print n }
BEGIN { a = "10"; b = 9; print (a < b), (a + 0 < b); c = "abc"; print (c < 1) }
BEGIN { if (!x) print "unset"; if (x == 0) print "zero"; if (x == "") print "empty"; print length(x) }
BEGIN { x[1]; print x[1] == 0, x[1] == "" }
BEGIN { print index("foobar", "bar") ? "in" : "out" }
BEGIN { print 5 % 3, -5 % 3, 5 % -3, 5.5 % 2, 1e18 % 7 }
BEGIN { print 1/0 }
BEGIN { print 5 % 0 }
BEGIN { print substr("hello", 2, 1.5), substr("hello", 1.9), substr("hello", -1), substr("hello", 0, 2) }
BEGIN { printf "%s %s %s\n", "a", "b" }
BEGIN { printf "%d %d\n", 1, 2, 3 }
BEGIN { printf "no newline" }
BEGIN { printf "%5c|%-5c|\n", "x", "y"; printf "%.3d|%8.3d|%-8.3d|\n", 5, 5, 5; printf "%+.2e\n", 12345 }
BEGIN { printf "%s\n" , "a" "b" ; printf("%s %s\n", "x", "y") }
BEGIN { printf "%i|%5s|%05s|%x\n", "3x", "é", "ab", -1 }
BEGIN { printf "%.0f %.0f %.0f %.0f\n", 0.5, 1.5, 2.5, 3.5; printf "%.10g %.20g\n", 0.1, 0.1 }
BEGIN { printf "%2$s %1$s\n", "a", "b" }
BEGIN { printf "%'d\n", 1234567 }
# a comment only
BEGIN { # comment
print "x" # more
}
BEGIN { print "a",
"b" }
BEGIN { x = 1 +\
2; print x }
BEGIN { if (1 &&
1) print "ok"
else
print "no" }
BEGIN { if (1)

print "blank lines" }
BEGIN { for (i = 0;
i < 2;
i++)
print i }
BEGIN { a = "x" ; ; ; print a }
function f(a,
b) { return a b }
BEGIN { print f("x",
"y") }
function f(x)
{ return x }
BEGIN { print f(2) }
BEGIN	{ print length }	END { print "e" }
BEGIN { print substr("abc", 2) > "/dev/stdout"; print "z" }
BEGIN { "echo 1 2 3" | getline a; split(a, b); print b[1] + b[3] }
BEGIN { "echo 5" | getline a["x"]; print a["x"] + 1 }
BEGIN { cmd = "cat f1"; while ((cmd | getline l) > 0) c++; close(cmd); while ((cmd | getline l) > 0) c++; print c }
BEGIN { getline l < "f1"; getline m < "f1"; print l "|" m; close("f1"); getline l < "f1"; print l }
BEGIN { getline < "f1"; print $0, NF, NR }
BEGIN { print getline < "f1"; print $0 }
BEGIN { print (getline < "f1") + 5 }
BEGIN { x = "f" 1; while ((getline l < x) > 0) k++; print k }
BEGIN { "echo " "hi" | getline z; print z }
BEGIN { print "a" "b" > "out" 3; close("out3"); getline l < "out3"; print l }
BEGIN { print NR = 5, NR; NF = 3; print NF; print NF++ , NF }
BEGIN { print 1 == 1 == 1 }
BEGIN { print 1 < 2 }
BEGIN { a = b = 3; print a, b; a += b -= 1; print a, b }
BEGIN { print a = 1, a }
BEGIN { x = 3; print x ~ 3, x ~ "3", 33 ~ x }
BEGIN { print !x + 1, !x " " 1, -x "", 2 * -3, 2 - - 3, 2 ^ -1 }
BEGIN { print 1 - 1 " " 1, 6 / 2 / 3, 2 * 3 % 4, 10 - 3 - 2 }
BEGIN { print 1 || 0 && 0, (1 || 0) && 0, !1 || 1, 1 ? 2 ? 3 : 4 : 5, 0 ? 1 : 0 ? 2 : 3 }
BEGIN { a = 1; a ? b = 2 : b = 3; print b }
BEGIN { print x = "a" "b", x; print (x = 5) * 2 }
BEGIN { $2 = "x"; print; print $1 "|" $2 }
BEGIN { getline a[1]; getline a[2]; print a[2], a[1] }
BEGIN { delete a; a[1]; delete a; print length(a) }
BEGIN { while ("echo a" | getline > 0) print "got", $0 }
BEGIN { if (("f1" | getline) > 0) print; print "x" } # no such command
BEGIN { print substr("hello world", index("hello world", " ") + 1) }
BEGIN { printf "%s %s %s\n", 1e3, 1000000000000, 0x7fffffff; print 1000000000000000000000 }
BEGIN { print length(sprintf("%c", 228)), sprintf("%c", "") "|", sprintf("%c", 0) "|" }
BEGIN { print toupper(123) + 1, tolower("ÀÉ") }
BEGIN { print "A" < "a", "a" < "B", "é" < "z", "" < "a", 2 < 10, "2" < "10" }
BEGIN { RS = "x"; } { print NR, $0 } END { print RT "|" }
BEGIN { RS = "\0" } { print length($0) }
BEGIN { RS = "" ; FS = "b" } { print $1 "|" $2; print NF }
BEGIN { RS = "\n" ; ORS = "\n\n" } 1
BEGIN { f["x"] = 1; f["y"] = 2; for (k in f) s += f[k]; print s }
function f(a, b) { a = 5; b[1] = 6 } BEGIN { x = 1; f(x, y); print x, y[1] }
function f(a) { return a[1] } BEGIN { b[1] = "q"; print f(b) }
function r(n, a) { if (n == 0) return length(a); a[n] = n; return r(n - 1, a) } BEGIN { print r(5) }
function r(n, loc) { loc = n; if (n > 0) r(n - 1); return loc } BEGIN { print r(5) }
function f(s) { sub(/a/, "b", s); return s } BEGIN { x = "aa"; print f(x), x }
function f(a) { $0 = "new rec"; return $1 } { print f(1), $2 }
function max(a, b) { return a > b ? a : b } { m = max(m, $2) } END { print m }
func f(x) { return x + 1 } BEGIN { print f(1) }
BEGIN { print f(1) } function f(x) { return x "z" }
BEGIN { f (1) } function f(x) { print x }
BEGIN { print undefined_fn(1) }
BEGIN { print substr("a") }
BEGIN { print 1 +* 2 }
BEGIN { getline x y; print x }
BEGIN { a[1] = 1; print a }
BEGIN { a = 1; a[1] = 2 }
function f(f) { } BEGIN { }
{ print > "/nonexistent/dir/x" }
BEGIN { print "to stderr" > "/dev/stderr"; print "out" }
BEGIN { next }
BEGIN { return }
BEGIN { break }
BEGIN { regex = "^[0-9]+$"; print "123" ~ regex, "12a" ~ regex; r = @/a+/; print "caat" ~ r }
BEGIN { print length(a), length(a) } 
BEGIN { a["x"] = 1; b = "x"; print a[b], a["x" ""], a[b "y"] == "" }
BEGIN { printf "%s", "" ; print "" ; print "" "" }
BEGIN { print -3 % 2, (-3) ^ 3, (-8) ^ (1/3) }
BEGIN { print 1e-320, 5e-324, 2 ^ -1074, 1.7976931348623157e308 }
BEGIN { print 3 " " 4 + 1, 3 4 + 1, "3" + "4", "3" "4" + 1 }
BEGIN { print int("0x1f"), "0x1f" + 1, int(" 12 "), " 12 " + 0, "1 2" + 0 }
{ print ($3 == 0), ($3 == ""), ($9 == 0), ($9 == "") }
$3
$3 { print "t" }
$0
BEGIN { while (i++ < 3) for (j = 0; j < 2; j++) { if (j) continue; print i, j } }
BEGIN { for (i in ARGV) n++; print n }
BEGIN { ARGV[ARGC++] = "f2" } { print FILENAME ":" $1 }
BEGIN { delete ARGV[1] } { print FILENAME ":" $1 }
BEGIN { ARGV[1] = "x=7" } { exit } END { print x }
END { print FILENAME, x }
BEGINFILE { print "begin", FILENAME, FNR } ENDFILE { print "end", FILENAME, FNR } { print $1 }
BEGINFILE { if (ERRNO) { nextfile } } END { print NR }
@include "nothing"
BEGIN { print PROCINFO["version"] != "", PROCINFO["pid"] > 0 }
BEGIN { print length(PROCINFO["FS"]), PROCINFO["FS"] }
BEGIN { print strftime("%s", 5), strftime("%d/%m/%y %I %M", 1e9), length(strftime()) > 10 }
BEGIN { printf "%s\n", strftime("%Y", "x") }
BEGIN { x = "abc"; x = x x; x = x x; print x, length(x) }
BEGIN { n = split("a:b:c", a, ":"); a[2] = ""; for (i = 1; i <= n; i++) s = s "," a[i]; print substr(s, 2) }
BEGIN { print "x" "y" == "xy", ("x" "y") == "xy", 1 " " 1 == 1 }
BEGIN { print 10 " " 9 < 5, 2 < 3 " " }
BEGIN { a["b"]["c"]["d"] = 1; print length(a["b"]["c"]); delete a["b"]["c"]; print length(a["b"]) }
function walk(t, k) { for (k in t) if (isarray(t[k])) walk(t[k]); else print k, t[k] } BEGIN { a[1][2] = 3; a[4] = 5; walk(a) }
BEGIN { split("a b", a[1]); print a[1][2], length(a[1]) }
BEGIN { a = 5; { a = 6; { print a } } }
BEGIN { print; print "" ; print $0 }
BEGIN { printf("%s\n", "p") > "/dev/stdout" }
BEGIN { print(1)(2) > "/dev/stdout"; print (1)(2) }
BEGIN { print (1)+2, (3) }
BEGIN { print (1,2)(3) }
BEGIN { x = "a"; x = x "b" > "c"; print x }
{ print $1$2, $1 $2, $NF$1 }
{ $1 += 0 } 1
{ $1 = $1 / 3 } 1
{ $2 = 1e6; $3 = 0.1 + 0.2 } 1
{ sum += $1; n++ } END { if (n) print sum / n }
{ gsub(/[ \t]+/, " "); sub(/^ /, ""); print }
{ gsub("[^a-z]", ""); print length, $0 }
{ gsub(/b|c/, "<&&>"); print }
{ $0 = tolower($0); gsub(/[[:punct:]]/, ""); for (i = 1; i <= NF; i++) w[$i]++ } END { n = asorti(w, s); for (i = 1; i <= n; i++) print s[i], w[s[i]] }
'''.strip('\n')
# programs: one per line, continued while the braces do not match
progs=[]; cur=''
def complete(t):
    d=0; q=False; i=0
    while i<len(t):
        c=t[i]
        if q:
            if c=='\\': i+=1
            elif c=='"' or c=='\n': q=False
        elif c=='"': q=True
        elif c=='{': d+=1
        elif c=='}': d-=1
        i+=1
    return d<=0
for l in P.split('\n'):
    cur = l if not cur else cur+'\n'+l
    if complete(cur) and not cur.rstrip().endswith(',') and not (cur.startswith('function') and '{' not in cur):
        progs.append(cur); cur=''
if cur: progs.append(cur)
F1 = b"abc 12 3.5\nb 3 7 aab\n\n10 9 0\nabc,def,\"g,h\" x|y  z \n1\t2\t3\n\n\nabba 1e3 0x1F\nh\xc3\xa9llo w\xc3\xb6rld 5"
F2 = b"one two\nthree\n10 10 10\n"
env={'PATH':os.environ['PATH'],'HOME':'/root','LC_ALL':'C.UTF-8','TZ':'UTC'}
def run(exe, args):
    d=tempfile.mkdtemp(prefix='aw'); 
    try:
        open(d+'/f1','wb').write(F1); open(d+'/f2','wb').write(F2)
        try: r=subprocess.run([exe]+args,cwd=d,env=env,capture_output=True,timeout=20,stdin=open(d+'/f2'))
        except subprocess.TimeoutExpired: return ('timeout',b'',b'')
        return r.returncode,r.stdout,r.stderr
    finally: shutil.rmtree(d)
extra=[['-F,','{print $2}','f1'],['-F','\\t','{print $2}','f1'],['-Ft','{print $2}','f1'],['-F','t','{print $2}','f2'],['-F','','{print $2}','f1'],['-F ','{print $2}','f1'],
 ['-v','x=a\\tb','BEGIN{print x}'],['-vx=5','BEGIN{print x+1, x<10}'],['-v','x=5','-v','y=x','BEGIN{print x y}'],['-v','1x=5','BEGIN{print x}'],
 ['{print x, $1}','x=1','f2','x=2','f2'],['END{print x}','f2','x=9'],['{print}','FS=e','f2'],['{print $1}','FS=e','f2'],['{print}'],['{print FILENAME "|" $1}','-'],['{print FILENAME "|" $1}'],
 ['{print FILENAME "|" $1}','nofile','f2'],['BEGIN{print "x"}','nofile'],['END{print NR}','nofile'],['{print $1}','f2','nofile'],
 ['--','{print $1}','f2'],['-f','nofile'],['-e','BEGIN{print 1}','-e','BEGIN{print 2}'],['--version'][:0]+['BEGIN{print ARGC; for(i=0;i<ARGC;i++)print ARGV[i]}','a','-b','c=d'],
 ['--field-separator=,','{print $1}','f1'],['--assign','x=3','BEGIN{print x}'],['-F:','-v','OFS=-','{$1=$1;print}','f1'],['-F','|','{print $2}','f1'],['-F','.','{print $2}','f1'],['-F','[.,]','{print $2}','f1'],['-F','a|b','{print $2}','f1'],
 ['{print}','.'],[''],['','f1'],['BEGIN{printf "%s %s", ARGV[1], ARGV[2]}','x\\ty','é'],['-v','NF=3','BEGIN{print NF}'],['-v','a=1e3','BEGIN{print a, a==1000, a+0}'],['-v','a=','BEGIN{print a=="", a==0}'],['{ print $1 }','RS=','f1'],['{ print $1 }','OFS=x','NR=10','f2']]
only=sys.argv[1:]
bad=0; n=0
for a in [[p,'f1','f2'] for p in progs]+extra:
    n+=1
    if only and not str(n) in only: continue
    g=run('/usr/bin/gawk',a); o=run('/tmp/ub/awk',a)
    same = g[0]==o[0] and g[1]==o[1] and (bool(g[2])==bool(o[2]))
    if not same or only:
        bad+=1
        print('---',n,a if len(a[0])<3 or a[1:]!=['f1','f2'] else a[0]); print(' G',g[0],g[1][:600],g[2][:200]); print(' O',o[0],o[1][:600],o[2][:200])
print(n,'programs',bad,'differ')
