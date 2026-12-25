# make: variables and functions. What it says to stderr counts here.
m() { printf '$ make %s\n' "$*"; make "$@" 2>&1; echo "= $?"; }
mf() { n=$((n + 1)); echo "--- $n $1"; mkdir "$n"; cd "$n" || exit; cat > Makefile; }
unset MAKEFLAGS MAKELEVEL MFLAGS

mf "kinds of variables" <<'E'
A = $(B) x
B = 1
C := $(B)
B = 2
D ?= d
B2 ?= $(NO)
D ?= e
A += y
C += $(B)
C += z
E ::= $(B)
F != echo a; echo b
G=no blank
  H   =   blanks around   
I = trailing # comment
J = a \
    b \
	c
K = a\#b
L = $$HOME $$$$
M = $(N)$(N)
N = n
empty =
all:
	@echo 'A=[$(A)] B=[$(B)] C=[$(C)] D=[$(D)] E=[$(E)] F=[$(F)] G=[$(G)] H=[$(H)] I=[$(I)] J=[$(J)] K=[$(K)] L=[$(L)] M=[$(M)] e=[$(empty)]'
	@echo '$(flavor A) $(flavor C) $(flavor E) $(flavor F) $(flavor nothing) $(origin A) $(origin CC) $(origin nothing) $(origin PATH) $(origin @) $(origin Z)'
	@echo '$(value A) $(value nothing) $(value L)'
E
m
m Z=1 B=9
m D=x C:=q
D=env m
D=env m -e
cd ..

mf "references" <<'E'
a.b = dotted
a_b = under
one = two
two = three
three = four
x = X
SRC = a.c b.c dir/c.c d.h e.c.c
all:
	@echo '$x $(x) ${x} $(one) $($(one)) $($($(one))) ${${one}} $($(x))'
	@echo '$(a.b) $(a_b) $(a$(empty).b)'
	@echo '$(SRC:.c=.o) | $(SRC:%.c=%.o) | $(SRC:%.c=obj/%.o) | ${SRC:.c=} | $(SRC:c=C) | $(SRC:%=<%>)'
	@echo '$(SRC:dir/%.c=%) $(one:two=2) $(nothing:.c=.o)'
	@echo '$(SRC:.$(a)c=.o)'
	@echo '$ $(  )$() end'
	@echo '$(if $(x),$(one),no) $(if ,yes,no) $(if  ,yes) $(if a,b)'
E
m
cd ..

mf "text functions" <<'E'
comma = ,
empty =
space = $(empty) $(empty)
L = foo.c bar.h  baz.c	foo.c sub/x.tar.gz noext .hidden dir.d/file
all:
	@echo '$(subst a,b,banana) $(subst aa,b,aaaaa) $(subst ,x,ab) $(subst $(space),$(comma),a b c)'
	@echo '$(patsubst %.c,%.o,$(L)) | $(patsubst foo%,%bar%,foox foo) | $(patsubst x,y,x xx x) | $(patsubst %.c,o,a.c b.d)'
	@echo '[$(strip   a   b	c  )] [$(findstring a,a b)] [$(findstring a,b)] [$(strip )]'
	@echo '$(filter %.c %.h,$(L)) | $(filter-out %.c,$(L)) | $(filter foo.c .hidden,$(L)) | $(filter-out foo.c bar.h,$(L)) | $(filter %,a b)'
	@echo '$(sort c b a c b C B) $(sort ) | $(word 2,a b c)$(word 9,a b) | $(wordlist 2,3,a b c d) $(wordlist 3,2,a b c) $(wordlist 2,99,a b c) | $(words a b  c) $(words ) | $(firstword a b) $(lastword a b c) $(firstword )$(lastword )'
	@echo '$(dir $(L)) | $(notdir $(L)) | $(suffix $(L)) | $(basename $(L))'
	@echo '$(dir / a/ /a a/b/ ..) | $(notdir / a/ /a) | $(suffix a.b/c a. .a a.b.c) | $(basename a.b/c a. .a a.b.c a.b/c.d)'
	@echo '$(addsuffix .c,a b) $(addprefix p/,a b) $(addsuffix x,) | $(join a b c,1 2) $(join a,1 2 3) $(join ,)'
	@echo '$(foreach i,1 2 3,<$i>) $(foreach i,a b,$(foreach j,1 2,$i$j)) $(foreach i,,x) [$(i)]'
	@echo '$(or a,b) $(or ,b) $(or ,,) $(and a,b) $(and a,,b) $(and a) | $(or $(empty),$(space),c)'
	@echo '$(abspath /a/../b /a//b/. /..) $(realpath /) $(realpath /no/such)'
	@echo '$(patsubst a\%b,x,a%b axb) $(patsubst %\%,x\%%,a%) $(filter a\%,a% ab)'
	@echo '$(subst x,$(comma),axb) $(subst a,(b,xax) ${subst a,)b,xax}'
E
m
cd ..

mf "call, eval, value" <<'E'
rev = $(2) $(1)
rec = $(if $(1),$(firstword $(1)) $(call rec,$(wordlist 2,99,$(1))),end)
map = $(foreach a,$(2),$(call $(1),$(a)))
o = $(origin $(1))
args = 0=$(0) 1=[$(1)] 2=[$(2)] 3=[$(3)]
simple := s $(1)
define prog
$(1): $(2)
	@echo making $$@ from $$^ for $(1)
endef
define two
@echo one
@echo two $(1)
endef
define nested
define inner
i $(1)
endef
endef
$(eval $(call prog,p1,q1 q2))
$(eval $(call prog,p2,q3))
$(eval X = 5)
$(eval Y := $(X)$$(X))
$(eval $(value nested))
$(foreach v,a b,$(eval V_$v = val-$v))
all: p1 p2
	@echo '$(call rev,a,b) | $(call rec,1 2 3) | $(call map,o,rev CC no) | $(call args,x) | $(call args,x,y,z,w) | $(call args, x , y ) | $(call simple,1) | $(call nope,1)'
	@echo '$(X) $(Y) $(V_a) $(V_b) $(call inner,7) | $(call subst,a,b,banana) $(call words,a b c)'
	$(call two,x)
	$(two)
	@echo '$(value prog)' | head -n 1
q1 q2 q3: ; @echo $@
E
m
cd ..

mf "define" <<'E'
define A =
line 1
  line 2
	tab line

endef
define B :=
$(X) now
endef
define C +=
first
endef
define C +=
second
endef
define D
endef
define E
a \
b
# no comment
endef
X = x
override define F
over
endef
export A E
all:
	@echo '$(subst $(nl),|,$(B)) $(C) [$(D)] $(F)'
	@printf '%s|\n' "$$A" "$$E"
E
m
m F=cmd
cd ..

mf "export" <<'E'
export A = 1
B = 2
export B
C = 3
export
unexport C
D = $(A)$(B)
E-F = dash
export G := g
unexport HOME
PATH := $(PATH)
all:
	@echo "$$A $$B [$$C] $$D $$G [$$HOME] $(HOME)"
	@env | grep -c '^E-F' || :
	@echo "$$MAKELEVEL $(MAKELEVEL) $$X $$MAKEFLAGS"
one: A = 7
one: export H = h$(A)
one: ; @echo "$$A $$H"
E
m | sed "s|$HOME|HOME|g"
m X=y one
cd ..

mf "command line and override" <<'E'
override A = file
B = file
override B += more
override C += more
C += lost
D := file
all: ; @echo '$(A) | $(B) | $(C) | $(D) | $(origin A) $(origin B) $(origin D) | $(MAKEFLAGS) | $(MAKEOVERRIDES)'
E
m A=1 B=2 C=3 D=4 | sed 's/ | [^|]* | [^|]*$//'
m A=1 'D=a b' | sed 's/ | [^|]* | [^|]*$//'
m
cd ..

mf "undefine and mistakes in functions" <<'E'
A = 1
undefine A
B = 1
all: ; @echo '[$(A)] $(origin A)'
w0: ; @echo $(word 0,a)
wx: ; @echo $(word x,a)
wl: ; @echo $(wordlist 0,1,a)
rec: ; @echo $(R)
R = $(S)
S = $(R)
few: ; @echo $(subst a,b)
open: ; @echo $(subst a
err: ; @echo $(error told you $(B))
warn: ; @echo $(warning careful)$(info informed)done
E
for t in all w0 wx wl rec few open err warn; do m $t; done
cd ..

mf "error while reading" <<'E'
$(info reading)
$(warning first)
ifdef STOP
$(error stopped: $(STOP))
endif
all: ; @echo fine
E
m
m STOP=now
cd ..

mf "shell and files" <<'E'
A := $(shell echo a; echo b; echo)
S := $(shell exit 3)$(.SHELLSTATUS)
T := $(shell true)$(.SHELLSTATUS)
W := $(wildcard *.x) | $(sort $(wildcard *.y *.x)) | $(wildcard no*) | $(wildcard one.x no.x) | $(wildcard d/*)
$(file >out,line 1)
$(file >>out,line 2)
$(file >empty)
R := $(file <out)
N := [$(file <nothing)]
all:
	@echo '$(A) $(S) $(T) $(W) $(N)'
	@cat out; wc -c < empty
	@echo '$(words $(R)) $(notdir $(CURDIR)) $(MAKEFILE_LIST) $(MAKECMDGOALS) $(.DEFAULT_GOAL)'
E
mkdir d; touch b.x a.x one.x c.y d/1 d/2
m
m all
cd ..

mf "variables of targets" <<'E'
V = global
P = global
all: a b.o c
a: V = for-a
a: d ; @echo '$@ $(V)'
b.o: V := for-b
b.o: V += more
b.o: d2 ; @echo '$@ $(V) $(P)'
%.o: P = pattern
%.o: V = never
c: V += added
c: private P = mine
c: d3 ; @echo '$@ $(V) $(P)'
d d2 d3: ; @echo '$@ $(V) $(P)'
e f: override V = both
e f: ; @echo '$@ $(V)'
abc%: W = short
abcd%: W = long
abc%: W += plus
abcde: ; @echo '$(W)'
abcx: ; @echo '$(W)'
g: V ?= not
g: NEW ?= yes
g: ; @echo '$(V) $(NEW)'
E
m
m e f abcde abcx g
m V=cmd a b.o e
cd ..

mf "nothing more" <<'E'
E :=
A := x
A += $(E)
A +=
$(info [$(A)])
B = x
B += $(E)
B +=
$(info [$(B)] [$(value B)])
C := $(E)
C += $(E)
C += y
$(info [$(C)])
all: P += $(E)
all: P += z
all: A += q
all: ; @echo '[$(P)] [$(A)]'
E
m
cd ..

# the letters that makefiles look for are not in the names of long options
mf "options in MAKEFLAGS" <<'E'
MAKEFLAGS += $(MORE)
$(info [$(MAKEFLAGS)] [$(MFLAGS)] $(if $(findstring s,$(MAKEFLAGS)),silent))
.PHONY: all
all: ; @+echo '[$(MAKEFLAGS)] [$(MFLAGS)] $(X) $(origin X)' | sed 's/auth=[^] ]*/auth=/g'
E
m; m -j4; m -j; m -l 3; m -l 2.5 -Oline -j2; m -s; m -kn; m -qk; m -t; m -Beikr; m -R; m -k -S; m -I /tmp; m --trace; m -I. -k
m --no-print-directory; m X=1 Y=2; m X=1 'Y=2 3' X=4 -j2; m --eval=A=1 -k; m -w --no-print-directory; m -e MORE=-k; m -e
m MORE='-k -I /usr X=3'; m MORE='-rR X=3' Y=1 -j2
cd ..

mf "what it can do" <<'E'
$(info $(filter output-sync else-if grouped-target oneshell order-only extra-prereqs check-symlink undefine,$(.FEATURES)))
$(info $(origin MAKE_HOST) $(origin MAKE_VERSION))
all: ;
E
m
cd ..
