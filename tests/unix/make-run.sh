# make: running recipes. What it says to stderr counts here.
m() { printf '$ make %s\n' "$*"; make "$@" 2>&1; echo "= $?"; }
mf() { n=$((n + 1)); echo "--- $n $1"; mkdir "$n"; cd "$n" || exit; cat > Makefile; }
unset MAKEFLAGS MAKELEVEL MFLAGS

mf "up to date" <<'E'
all: a b
a: ; touch a
b: ; @touch b
c: a b
phony: ; @echo phony
.PHONY: phony none
none:
empty: ;
only: a
d: a ; @cp a d; echo made d
E
m; m; m a; m b c phony none empty only d; m a d Makefile; touch c; m c
cd ..

mf "signs" <<'E'
all:
	@echo silent
	-false
	-@false
	@-exit 4
	- @ echo both
	+echo plus
	@+-false
	@$(SILENT)
	$(empty)
	@
	-
	$(LOUD)
	echo one; \
	  echo two \
	  three
define SILENT
echo s1
-false
echo s2
endef
define LOUD
@echo l1
echo l2
endef
E
m; m -s; m -n
cd ..

mf "mistakes" <<'E'
all: a b c
a: ; @echo a; false
b: ; @echo b
c: b ; exit 7
d: c ; @echo d
sig: ; @kill -TERM $$$$
sig9: ; @kill -9 $$$$
two:
	@echo first
	false
	@echo never
nocmd: ; @./nothing-there 2>/dev/null
E
m; m -k; m -i; m -k d b; m sig; m sig9; m two; m nocmd; m -k a; m -k c d
m -n a c
cd ..

mf "half written" <<'E'
.DELETE_ON_ERROR:
all: a b c
a: ; echo x > a; false
b: ; echo x > b; false
c: ; echo c; false
.PRECIOUS: b
E
echo old > c
m -k; ls
cd ..

mf "half written, but left" <<'E'
a: ; echo x > a; false
E
m; ls; m
cd ..

mf "ignore and silent" <<'E'
.IGNORE: a
.SILENT: b
all: a b c
a: ; false
b: ; echo b
c: ; false
E
m
printf '.SILENT:\n.IGNORE:\n' >> Makefile; m
cd ..

mf "questions" <<'E'
all: a b
a: src ; touch a
b: ; @touch b
src:
n: ; @echo $(MAKE) is run anyway; exit 0
p: ; +@echo plus
q: ; @echo x
.PHONY: p
E
touch src
m -q; m; m -q; touch -d 2001-01-01 a; m -q; m -q n; m -q p; m -q q
m -n; m -t; m -t; rm a; m -t -s; ls; m -n n
cd ..

mf "as if" <<'E'
all: a b
a: x ; touch a
b: y ; touch b
x y: ; touch $@
E
m; m -W x; m -n -W y; m -B; sleep 0.05; touch x; m -o x; m -o a; m
cd ..

mf "the shell" <<'E'
SHELL = /bin/bash
all: ; @[[ a == a ]] && echo "$${BASH_VERSION:+bash}"
one: SHELL = /bin/echo
one: ; 'x  y' z
flags: .SHELLFLAGS = -ec
flags:
	@false; echo no
E
m; m one; m flags; SHELL=/bin/false m
cd ..

mf "one shell" <<'E'
.ONESHELL:
all:
	@a=1
	echo $$a
	@echo two
	-false
	exit 3
E
m; m -n
cd ..

mf "expanded first" <<'E'
all:
	@echo made > file
	@echo '$(shell cat file 2>/dev/null || echo not yet)' $(info said first)
E
m; m
cd ..

mf "makes in makes" <<'E'
export V = 1
W = w
all: ; @$(MAKE) -C sub W=2 two; echo back
fail: ; $(MAKE) -C sub fail
k: ; @$(MAKE) -C sub -k k2
quiet: ; @$(MAKE) --no-print-directory -C sub two
flags: ; @$(MAKE) --no-print-directory -C sub flags
E
mkdir sub; cat > sub/Makefile <<'E'
two: ; @echo '$(MAKELEVEL) $(V) $(W) $(origin V) $(origin W)'
fail: ; false
k2: x y
x: ; false
y: ; @echo y
flags: ; @echo '[$(MAKEFLAGS)] [$(MFLAGS)] $(X)'
E
at=$(pwd)
{ m; m fail; m k; m quiet; m -s; m -w quiet; m -n; m flags; m -k flags; m -ks flags X='a b'; m -C sub two; m --no-print-directory -C sub two; } | sed "s|$at|AT|"
MAKEFLAGS=ks m flags; MAKEFLAGS='-k X=1' m flags; MAKEFLAGS='X=y\ z' m flags
cd ..

mf "options of all kinds" <<'E'
all: ; @echo '$(A) $(MAKEFLAGS)'
E
m -s A=1; m --silent --keep-going A:=2; m --just-print; m -sk A=3 -- all; m --eval='A = 4'; m --always-make --question; m -k -S; m -r; m -R; m -rR --warn-undefined-variables
m --file=Makefile --directory=.  --no-print-directory
m -nonsense 2>&1 | grep -c .; make -j x 2>&1 | grep -c .
cd ..

mf "MAKEFLAGS in a makefile" <<'E'
MAKEFLAGS += -s
MAKEFLAGS += --no-builtin-rules
all: a.o ; echo quiet
E
touch a.c
m
cd ..

mf "groups of targets and time" <<'E'
all: x.h
x.h x.c: x.y ; @echo 'from $<'; touch x.c x.h
stamp: ; @touch stamp
gen: stamp ; @:
use: gen ; @echo use
E
touch x.y; m; m x.c; m use; m use
cd ..

mf "a recipe that changes nothing" <<'E'
all: out
out: mid ; @echo out; touch out
mid: src ; @echo mid, unchanged
src: ;
E
touch src mid out; m; sleep 0.05; touch src; m; m
cd ..

# Jobs that run together wait for one another, by files: `after NAME` until
# there is NAME.did, which `did NAME` makes. How fast the computer is does not
# matter.
cat > together.sh <<'E'
after() { i=0; until [ -e "$1.did" ] || [ $i -ge 200 ]; do i=$((i + 1)); sleep 0.05; done; }
did() { : > "$1.did"; }
E

mf "side by side" <<'E'
W := . ../together.sh;
all: a b c d
a: ; @$(W) after d; echo a; did a
b: ; @$(W) echo b; did b
c: b ; @$(W) after a; echo c after b
d: ; @$(W) after b; echo d; did d
bad: e1 e2 e3
e1: ; @$(W) after e2; did e1; false
e2: ; @$(W) did e2; after e1; sleep 0.5; echo e2 ends; echo e2 more
e3: e1 ; @echo never
in: i1 i2
i1: ; @$(W) cat; did i1
i2: ; @$(W) after i1; cat; echo i2
E
m -j; rm -- *.did; m -j4; m; m -j2 a b | sort; m -j 3 bad; rm e?.did; m -kj3 bad; echo text | m -j in
printf '.NOTPARALLEL:\n' >> Makefile; m -j
cd ..

mf "gathered output" <<'E'
W := . ../together.sh;
all: a b
a: ; @$(W) echo a1; did a1; after b1; echo a2; did a2
b: ; @$(W) after a1; echo b1; did b1; after a2; sleep 0.5; echo b2
lines: c d
c:
	@$(W) echo c1; did c1; after d1; echo c2
	@$(W) did c2; after d2; sleep 0.5; echo c3
d: ; @$(W) after c1; echo d1; did d1; after c2; echo d2; did d2
E
m -j; rm -- *.did; m -j -Otarget; rm -- *.did; m -j -O; rm -- *.did; m -j -Oline lines; rm -- *.did; m -j -Otarget lines
cd ..

mf "commands of nothing" <<'E'
a: ; \
 $(X)
b: ; @\
 $(X)
c:
	$(X) \
	$(X)
d: ; -@+
e: a b c ; \
 true $(X)
E
for t in a b c d e; do m $t; m -q $t; m -n $t; done
cd ..
