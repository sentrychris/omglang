# make: which rule makes a file. What it says to stderr counts here.
m() { printf '$ make %s\n' "$*"; make "$@" 2>&1; echo "= $?"; }
mf() { n=$((n + 1)); echo "--- $n $1"; mkdir "$n"; cd "$n" || exit; cat > Makefile; }
unset MAKEFLAGS MAKELEVEL MFLAGS

mf "rules with a %" <<'E'
all: a.o b.o sub/c.o x.z
%.o: %.c
	@echo '$@ from $< stem $* ($(@D) $(@F) $(<D) $(<F) $(*D) $(*F))'
%.z: %.y1 %.y2
	@echo 'z: $@ $^ $+ $?'
%.z: %.y3
	@echo 'other z: $@ $^'
lib%.a: ; @echo 'lib $*'
dir/%: ; @echo 'dir $*'
%.o: %.s ; @echo 'from s $@'
E
mkdir sub; touch a.c b.c b.s sub/c.c x.y3
m
m libx.a dir/a/b nothing
m c.o
touch c.s; m c.o
m lib.a
cd ..

mf "shortest stem and order" <<'E'
%.o: ; @echo '1 $@ $*'
a%.o: ; @echo '2 $@ $*'
ab%.o: ; @echo '3 $@ $*'
%c.o: ; @echo '4 $@ $*'
%.p: ; @echo first
%.p: ; @echo second
%.q: x ; @echo q1
%.q: y ; @echo q2
sub/%.r: ; @echo 'r1 $*'
%.r: ; @echo 'r2 $*'
x y: ; @echo $@
E
m z.o az.o abz.o abc.o x.p x.q sub/a.r a.r other/a.r
cd ..

mf "on the way" <<'E'
all: x.e
%.e: %.d ; cp $< $@
%.d: %.c ; cp $< $@
%.c: %.b ; cp $< $@
E
echo 1 > x.b
m
ls
m
touch -d '2001-01-01' x.e; m
m x.d
rm x.e; m
touch -d '2001-01-01' x.d; touch -d '2002-01-01' x.b; touch -d '2003-01-01' x.e; m
cd ..

mf "on the way, but kept" <<'E'
.PRECIOUS: %.d
.SECONDARY: x.c
all: x.e
%.e: %.d ; cp $< $@
%.d: %.c ; cp $< $@
%.c: %.b ; cp $< $@
E
echo 1 > x.b
m
ls
rm x.e; m; m
cd ..

mf "said to be on the way" <<'E'
.INTERMEDIATE: mid
end: mid ; cp mid end
mid: start ; cp start mid
start: ; echo s > start
E
m; ls; m
cd ..

mf "all is secondary" <<'E'
.SECONDARY:
all: x.e
%.e: %.d ; cp $< $@
%.d: %.c ; cp $< $@
E
echo 1 > x.c
m; rm x.d; m; ls
cd ..

mf "suffix rules" <<'E'
.SUFFIXES: .in .out2 .c
.in.out2: ; @echo '$< to $@ stem $*'
.c.x: ; @echo no
.in: ; @echo 'single $@ from $<'
E
touch a.in b.in
m a.out2 b
m c.x
cd ..

mf "no suffixes" <<'E'
.SUFFIXES:
all: a.o
E
touch a.c
m
cd ..

mf "built in" <<'E'
CC = echo cc
CXX = echo cxx
CFLAGS = -O
AS = echo as
all: a.o b.o c.o prog script d.s
E
touch a.c b.cc c.s prog.c d.S; echo 'echo hello' > script.sh
m | sed 's/ *$//'
m -r
m -n LDLIBS=-lm CFLAGS= prog
m -R CC=x a.o
cd ..

mf "built in, said anew or not wanted" <<'E'
%.o: %.c
%.o: %.c2 ; @echo 'c2 $@'
E
touch a.c b.c2
m a.o
m b.o
cd ..

mf "static patterns" <<'E'
OBJ = a.o b.o sub/c.o
all: $(OBJ) x.1
$(OBJ): %.o: %.c common.h | order
	@echo '$@: $< $^ | $| ($*)'
x.1 y.2: %.1: %.in ; @echo '$@ $<'
order common.h: ; @echo $@
E
mkdir sub; touch a.c b.c sub/c.c x.in
m
m y.2
cd ..

mf "several targets at once" <<'E'
all: a.x a.y b1 b2 c1 c2
%.x %.y: %.in
	@echo making $*.x $*.y; touch $*.x $*.y
b1 b2: ; @echo $@; touch $@
c1 c2 &: src
	@echo both, for '$@'; touch c1 c2
src: ; touch src
E
touch a.in
m; m; rm a.y c1; m; m -B
cd ..

mf "double colon" <<'E'
all: d p
d:: a ; @echo 'one $^ $?'; touch d
d:: b ; @echo 'two $^ $?'; touch d
p:: ; @echo always 1
p:: ; @echo always 2
a b: ; sleep 0.05; touch $@
E
m; m; touch -d 2030-01-01 b; m | sed 's/[0-9]* s in/N s in/'
cd ..

mf "colons do not mix" <<'E'
a: ; @echo 1
a:: ; @echo 2
E
m
cd ..

mf "only first" <<'E'
all: out/a out/b
out/%: %.c | out ; @echo '$@ $< [$|]'; touch $@
out: ; mkdir out
E
touch a.c b.c
m; sleep 0.05; touch out; m; touch a.c; m
cd ..

mf "last resort" <<'E'
all: a b.c
.DEFAULT: ; @echo 'default $@ [$<]'
a: x
E
m; m other
cd ..

mf "match anything" <<'E'
%:: %.gen ; @echo 'gen $@'
%: ; @echo 'any $@'
%.k: ; @echo 'k $@'
E
touch a.gen b.k.gen
m a b.k c c.k
cd ..

mf "VPATH" <<'E'
VPATH = src:other
vpath %.h inc
all: a.o prog
a.o: a.c a.h ; @echo '$@: $^ ($<) $(notdir $^)'
%.o: %.c ; @echo 'pattern $@: $^'
prog: b.o made ; @echo '$@: $^'
made: ; @echo 'should not be made'
E
mkdir src other inc; touch src/a.c other/b.c inc/a.h; touch other/made
m; m b.o
sed -i 's/^vpath.*/vpath %.h/; s/^VPATH/GPATH = src:other\nVPATH/' Makefile; m made a.o
cd ..

mf "second expansion" <<'E'
.SECONDEXPANSION:
main_OBJ = m.o n.o
lib_OBJ = l.o
main lib: $$($$@_OBJ) ; @echo '$@: $^'
%.o: $$(addprefix src/,$$*.c) %.h | $$(@D)/dir ; @echo '$@: $^ | $|'
m.h n.h l.h src/m.c src/n.c src/l.c dir ./dir: ; @echo 'need $@'
a: b $$< c ; @echo '$@: $^'
b c: ; @:
x.t y.t: %.t: $$(wildcard $$*.*) $$(subst x,z,$$*) ; @echo '$@: $^'
z y x: ; @:
E
m main lib; m a x.t y.t
cd ..

mf "circles" <<'E'
a: b ; @echo a
b: c ; @echo b
c: a ; @echo c
d: d ; @echo d
E
m; m d
cd ..

mf "nothing made it" <<'E'
all: a b
a: missing ; @echo a
b: ; @echo b
E
m; m -k; m nope; m -k nope b; touch missing; m
cd ..

mf "a rule without a recipe" <<'E'
all: a ; @echo 'all $?'
a: FORCE ; @echo 'a $?'
FORCE:
b: c ; @echo 'b $?'
c: d
d: ; @echo d
E
m; touch a b c; m b
cd ..
