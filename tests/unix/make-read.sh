# make: how makefiles are read. What it says to stderr counts here.
m() { printf '$ make %s\n' "$*"; make "$@" 2>&1; echo "= $?"; }
mf() { n=$((n + 1)); echo "--- $n $1"; mkdir "$n"; cd "$n" || exit; cat > Makefile; }
unset MAKEFLAGS MAKELEVEL MFLAGS

mf "conditions" <<'E'
A = 1
B =
C = $(B)
ifeq ($(A),1)
$(info eq 1)
else
$(info no 1)
endif
ifeq "$(A)" '2'
$(info 2)
else ifeq ($(A), 1)
$(info 2 else)
else
$(info 2 no)
endif
ifneq ($(A),1)
$(info ne)
ifdef A
$(info inside)
else
$(info inside no)
endif
else
$(info ne no)
endif
ifdef B
$(info B)
endif
ifdef C
$(info C is set)
endif
ifndef D
$(info D is not)
endif
ifeq (,$(strip $(B) ))
$(info empty)
endif
ifeq ($(subst x,y,(a,b)),(a,b))
$(info brackets)
endif
  ifdef A  # comment
    $(info indented)
  endif # comment
name = A
ifdef $(name)
$(info by name)
endif
all:
ifdef A
	@echo with A
else
	@echo without
endif
	@echo after
E
m
m A=
cd ..

mf "lines" <<'E'
# a comment \
goes on
A = a \
  b\
c
all: one \
     two # comment
	@echo $@ $(A) \
	   goes on
	@echo 'quoted \
	text'
	@echo "a\\"
	# a comment for the shell
	@echo '# no comment'
	
one:;@echo $@
two: ; @echo $@ ; echo \# $$# "$$(echo x)"

    # indented comment
	# with a tab
three:
	@echo $@
E
m
m three
cd ..

mf "include" <<'E'
include one.mk
-include nothing.mk
sinclude nothing2.mk
include $(wildcard sub/*.mk) two.mk
all: ; @echo '$(ONE) $(TWO) $(SUB) $(MAKEFILE_LIST)'
E
mkdir sub inc
echo 'ONE = 1' > one.mk; echo 'TWO := $(lastword $(MAKEFILE_LIST))' > two.mk; echo 'SUB = s' > sub/s.mk
m
echo 'include three.mk' >> Makefile
m
echo 'THREE = 3' > inc/three.mk
m -I inc
m -Iinc -f Makefile -f one.mk
cd ..

mf "makefiles that are made" <<'E'
include gen.mk
all: ; @echo 'got $(GEN) $(MAKE_RESTARTS)'
gen.mk: src
	@echo making gen.mk
	@echo "GEN = $$(cat src)" > $@
E
echo 1 > src
m
m
touch -d 2001-01-01 gen.mk
m
cd ..

mf "makefiles that cannot be made" <<'E'
-include maybe.mk
include must.mk
all: ; @echo $@
maybe.mk: ; false
must.mk: ; @echo trying; exit 3
E
m
sed -i '/^include/d' Makefile
m
cd ..

mf "mistakes: separator" <<'E'
A = 1
this is nothing
E
m
cd ..
mf "mistakes: blanks" <<'E'
all:
        echo x
E
m
cd ..
mf "mistakes: endif" <<'E'
ifdef A
all: ; echo
E
m
cd ..
mf "mistakes: extra" <<'E'
endif
E
m
cd ..
mf "mistakes: else" <<'E'
else
E
m
cd ..
mf "mistakes: define" <<'E'
define A
x
E
m
cd ..
mf "mistakes: condition" <<'E'
ifeq a b
endif
E
m
cd ..
mf "mistakes: recipe first" <<'E'
	echo x
all: ; echo y
E
m
cd ..
mf "mistakes: no target" <<'E'
A = 1
E
m
m nothing
cd ..
mkdir none; cd none || exit
m
m x
m -f no.mk
cd ..

mf "names of makefiles" <<'E'
all: ; @echo Makefile
E
echo 'all: ; @echo makefile' > makefile
m
echo 'all: ; @echo GNUmakefile' > GNUmakefile
m
m -f Makefile
echo 'all: ; @echo from stdin' | m -f -
mkdir sub; echo 'all: ; @pwd | sed s,.*/,,' > sub/Makefile
m -s -C sub
m -s -C . -C sub
m -C no
cd ..

mf "backslashes and other prefixes" <<'E'
.RECIPEPREFIX = >
all: a
> @echo $@
> @echo a \
>  b
.RECIPEPREFIX =
a:
	@echo $@
E
m
cd ..

mf "strange names" <<'E'
all: a\:b c\#d sp%c ./dot .//dots
	@echo '$^ | $<'
a\:b: ; @echo '$@'
c\#d: ; @echo '$@'
sp\%c: ; @echo '$@'
dot dots: ; @echo '$@'
T = x y
$(T): ; @echo '$@'
$(T:%=%.z): ; @echo '$@'
W := z:
$(W) x ; @echo '$@ from $^'
E
m
m x.z y.z z ./x
cd ..

mf "several rules for one" <<'E'
all: a b
a: one
a: two ; @echo '$@: $^ | $<'
a: three
b: ; @echo first
b: ; @echo second
one two three: ; @echo $@
E
m
cd ..

mf "eval of rules" <<'E'
define T
$(1)-target: $(1)-dep
	@echo $$@ $$< $(1)
$(1)-dep: ; @echo $$@
all:: $(1)-target
endef
$(foreach p,x y,$(eval $(call T,$(p))))
all:: ; @echo all
E
m
cd ..

# as Linux finds its configuration
mf "files that begin with ./" <<'E'
all: ; @echo $(MAKEFILE_LIST)
-include ./conf/auto.conf.cmd
include ./conf/auto.conf ././conf/m*.mk
%/auto.conf %/auto.conf.cmd: src ; @echo 'sync $@ $*'; mkdir -p conf; echo A=1 > conf/auto.conf; echo > conf/auto.conf.cmd; echo > conf/more.mk
src: ; touch src
E
m; m; m -f ./Makefile
cd ..
