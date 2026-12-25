# patch: what diff has written down is done, undone, and refused where it does
# not fit. GNU patch 2.7.6
t() { printf '%s\n' "\$ patch $*"; patch "$@" < /dev/null; echo "= $?"; ls | tr '\n' ' '; echo; }
echo "-- three forms"
seq 20 > a; seq 20 | sed 's/^5$/five/; s/^15$/fifteen/' > b
diff -u --label a --label b a b > u; diff -c --label a --label b a b > uc; diff a b > un
for f in u uc un; do cp a x; t x $f; cmp x b; t -R x $f; cmp x a; done
patch x < u; echo "= $?"; cmp x b
echo "-- done already"
t x u; rm x.rej
t -N x u; cat x.rej; rm x.rej
t -t x u; cmp x a; rm x.orig
t -N -R x u; rm x.rej
cp b x; t -f x u; rm x.rej x.orig x
echo "-- another place, and nearly"
(echo y; seq 20) > x; t x u; diff x b; rm x x.orig
sed 's/^3$/drei/' a > x; t -s x u; cat x; rm x x.orig
sed 's/^3$/drei/' a > x; t -F 0 x u; cat x.rej; rm x x.orig x.rej
sed 's/^4$/vier/' a > x; t -b -z .old x u; cat x.rej; diff x a; rm x x.old x.rej
sed 's/^4$/  4/; s/^6$/6 /' a > x; t -l -r left x u; diff x b; rm x
seq 5 > x; t --no-backup-if-mismatch -r - x u; rm x
echo "-- names"
mkdir -p d/e; cp a d/e/f
sed 's/^--- a/--- p\/q\/d\/e\/f/; s/^+++ b/+++ r\/q\/d\/e\/f/' u > deep
t -p2 -i deep; diff d/e/f b
t -p2 -R -d . -i deep; t -p1 -d d -i ../deep; t -p3 -d d -i deep; t -i deep
t -p0 --dry-run -i u
sed 's/^--- a/--- ..\/a/; s/^+++ b/+++ ..\/a/' u > outside; t -p0 -i outside | sed 's/^Ignoring.*/Ignoring/'
sed 's/^--- a.*/--- a b\tnow/; s/^+++ b.*/+++ a b\tnow/' u > blank; cp a 'a b'; t -i blank; rm 'a b'
echo "-- made and gone"
printf -- '--- /dev/null\n+++ n/new\n@@ -0,0 +1,2 @@\n+hi\n+there\n' > c
t -p0 -i c; cat n/new; t -p0 -i c; t -p0 -N -i c; t -p0 -R -i c; t -p0 -R -i c
printf 'a\nb\n' > e; : > z; diff -u --label e --label z e z > ez; sed 's/^+++ z/+++ \/dev\/null/' ez > ed
t -i ed; printf 'a\nb\nc\n' > e; t -i ed; cat e; rm e
printf 'a\nb\n' > e; t -E -i ez e; printf 'a\nb\n' > e; t -i ez e; wc -c < e; rm e
printf -- '--- f\tThu Jan  1 00:00:00 1970\n+++ f\t2020-01-01 00:00:00 +0000\n@@ -0,0 +1 @@\n+hi\n' > c; t -i c; t -R -i c
echo "-- no newline at the end"
printf 'x' > o; printf 'x\n' > o2; diff -u o o2 > oo; diff -u o2 o > oq; t o oo; cmp o o2; t o oq; od -c o; t o2 oq; od -c o2; rm o*
echo "-- into another file"
t -o out a u; cmp out b; t -o - a u; rm out
echo "-- several, and other things between them"
{ echo "From somebody"; echo; echo "Index: m1"; cat u; echo "-- "; echo "2.0"; sed 's/^--- a/--- m2/; s/^+++ b/+++ m2/' u; } | sed 's/^--- a/--- m1/; s/^+++ b/+++ m1/' > mail
cp a m1; cp a m2; t -i mail; cmp m1 b; cmp m2 b; rm m1 m2
sed 's/$/\r/' mail > win; cp a m1; cp a m2; t -i win; cmp m1 b; rm m1 m2
echo "-- from git, where b becomes c while a becomes b"
seq 12 > a; seq 40 54 > b; mkdir s; seq 70 80 > s/m; echo x > run; seq 3 > gone; seq 90 95 > 'ä b'; rm -f e z
cat > g <<'END'
diff --git a/a b/a
deleted file mode 100644
index 08fe19c..0000000
--- a/a
+++ /dev/null
@@ -1,12 +0,0 @@
-1
-2
-3
-4
-5
-6
-7
-8
-9
-10
-11
-12
diff --git a/b b/b
index 707e368..be41f20 100644
--- a/b
+++ b/b
@@ -1,15 +1,13 @@
-40
-41
-42
-43
-44
-45
-46
-47
-48
-49
-50
-51
-52
-53
-54
+1
+2
+3
+4
+5
+6
+7
+8
+9
+10
+11
+12
+z
diff --git a/b b/c
similarity index 95%
copy from b
copy to c
index 707e368..4705f2b 100644
--- a/b
+++ b/c
@@ -13,3 +13,4 @@
 52
 53
 54
+y
diff --git a/gone b/gone
deleted file mode 100644
index 01e79c3..0000000
--- a/gone
+++ /dev/null
@@ -1,3 +0,0 @@
-1
-2
-3
diff --git a/s/m b/n/k
similarity index 94%
copy from s/m
copy to n/k
index 3760ff7..f3a2516 100644
--- a/s/m
+++ b/n/k
@@ -9,3 +9,4 @@
 78
 79
 80
+w
diff --git a/nothing b/nothing
new file mode 100644
index 0000000..e69de29
diff --git a/prog b/prog
new file mode 100755
index 0000000..7218afe
--- /dev/null
+++ b/prog
@@ -0,0 +1 @@
+#!
diff --git a/run b/run
old mode 100644
new mode 100755
diff --git a/s/m b/s/m
index 3760ff7..2f70ec5 100644
--- a/s/m
+++ b/s/m
@@ -9,3 +9,4 @@
 78
 79
 80
+v
diff --git "a/\303\244 b" "b/\303\244 b"
index 16d6bd6..47b8546 100644
--- "a/\303\244 b"	
+++ "b/\303\244 b"	
@@ -4,3 +4,4 @@
 93
 94
 95
+u
END
t -p1 --dry-run -i g
t -p1 -i g; cat b c n/k s/m 'ä b'; for f in run prog b; do [ -x $f ]; echo "$f: $?"; done
t -p1 -N -i g; rm *.rej
sed '/^diff.*b\/c$/,$d' g > g2; t -p1 -R -i g2; seq 12 | cmp - a; seq 40 54 | cmp - b
echo "-- links: none is written through, and git's are made"
mkdir lk; echo secret > secret; seq 9 > lk/f; seq 9 > lk/g; ln -s ../secret lk/l; ln -s ../secret lk/f.rej; ln -s ../secret lk/g.orig
printf -- '--- lk/l\n+++ lk/l\n@@ -1 +1 @@\n-secret\n+known\n' > q; t -p0 -f -i q
printf -- '--- lk/f\n+++ lk/f\n@@ -4,3 +4,3 @@\n 4\n-x\n+five\n 6\n' > q; t -p0 -f -i q; [ -L lk/f.rej ]; echo "a link: $?"
printf -- '--- lk/g\n+++ lk/g\n@@ -4,3 +4,3 @@\n 4\n-5\n+five\n 6\n' > q; t -p0 -b -f -i q; [ -L lk/g.orig ]; echo "a link: $?"
cat secret
printf -- 'diff --git a/lk/n b/lk/n\nnew file mode 120000\n--- /dev/null\n+++ b/lk/n\n@@ -0,0 +1 @@\n+f\n\\ No newline at end of file\n' > q; t -p1 -f -i q; readlink lk/n
t -p1 -N -i q
printf -- 'diff --git a/lk/n b/lk/n\nindex 1234567..2345678 120000\n--- a/lk/n\n+++ b/lk/n\n@@ -1 +1 @@\n-f\n\\ No newline at end of file\n+g\n\\ No newline at end of file\n' > r; t -p1 -f -i r; readlink lk/n
t -p1 -R -f -i r; readlink lk/n; t -p1 -R -f -i q; ls lk
printf -- '--- /dev/null\n+++ lk/f\n@@ -0,0 +1 @@\n+new\n' > q; t -p0 -f -i q; head -n 2 lk/f
echo "-- mistakes (GNU's begins with files before it knows them)"
t -i /dev/null; echo junk > j; t -i j; t -i nosuch
printf -- '--- a\n+++ a\n@@ -1,3 +1,3 @@\n 1\nwhat\n' > j; t -i j | grep -v patching
printf -- '--- a\n+++ a\n@@ -1,3 +1,4 @@\n 1\n' > j; t -i j | grep -v patching
