# Conformance corpus driver. Sourced by tests/smoke.sh (portable
# backends) and tests/conformance.sh (native backends); not run directly.
#
# The corpus is two kinds of program:
#
#   tests/conformance/NAME.omg        must exit 0 and print exactly
#                                     NAME.expected
#   tests/conformance/fail/NAME.omg   must print NAME.expected, then die
#                                     with exit code 1 and an error of
#                                     the kind named on its
#                                     `# expect: Kind` line
#
# Only the error kind is compared, never the wording after the colon:
# the wording is allowed to differ between backends.
#
# A failing program may also have a NAME.traceback file: the `File ...,
# line N, in PROC` lines its traceback must consist of, with each path
# cut down to the file's name, and the `  ... N more calls ...` in it. Give one to a program whose point is
# where the traceback points. Leave it out where a tail call is in the
# picture, because back ends differ on which calls they turn into
# jumps, and a frame that was replaced is not in the traceback.
#
# The sourcing script provides `pass NAME` and `fail NAME DETAIL`, and a
# function `conf_run BACKEND FILE` that runs FILE on BACKEND, writing
# stdout to $CONF_DIR/out and stderr to $CONF_DIR/err and setting
# CONF_RC to the exit code. A backend that cannot even build the program
# should leave its build log in $CONF_DIR/err and set a non-zero CONF_RC.

conf_norm() { tr -d '\r'; }
# The same for the text in $conf_said, without a program. Whoever compares in another way (tests/kept.sh) changes both.
conf_tidy() { [[ "$conf_said" != *$'\r'* ]] || conf_said=${conf_said//$'\r'/}; }

# conf_text VARIABLE FILE [exactly]: the file without \r, and without the ends of lines behind its last one,
# as $(tr -d '\r' < FILE) has it. That starts two programs for a file of a few lines, which is
# 40 thousandths of a second on Windows, six thousand times. This starts none, but for a file with a 0 in it.
conf_text() {
    local conf_said=
    if IFS= read -r -d '' conf_said < "$2"; then conf_said=$(tr -d '\r\0' < "$2"; echo .); conf_said=${conf_said%.}; fi
    conf_tidy
    if [ -z "${3:-}" ]; then
        while [[ "$conf_said" == *$'\n' ]]; do conf_said=${conf_said%$'\n'}; done
    fi
    printf -v "$1" '%s' "$conf_said"
}

# The frames of a traceback on stdin, paths reduced to file names, and how many
# it leaves out. Not the lines of the source, which not all show.
conf_frames() { conf_norm | grep '^  File "\|^  \.\.\. ' | sed 's#File ".*[/\\]#File "#'; }

# conformance_program BACKEND LABEL FILE: one program on one backend.
conformance_program() {
    : > "$CONF_DIR/out"; : > "$CONF_DIR/err"
    conf_run "$1" "$3"
    conformance_judge "$2" "$3"
}

# conformance_judge LABEL FILE: did it do what it should? It has been run: $CONF_DIR/out, $CONF_DIR/err and $CONF_RC.
conformance_judge() {
    local label="$1" f="$2" name expected actual kind last frames marked
    name=${f##*/}; name=${name%.omg}
    conf_text expected "${f%.omg}.expected"
    case "$f" in
        */fail/*) ;;
        *)
            conf_text actual "$CONF_DIR/out"
            if [ "$CONF_RC" = 0 ] && [ "$actual" = "$expected" ]; then
                pass "$name ($label)"
            else
                fail "$name ($label)" "exit code $CONF_RC
$(diff <(echo "$expected") <(echo "$actual") | head -n 12)
$(conf_norm < "$CONF_DIR/err" | tail -n 6)"
            fi
            return ;;
    esac
    conf_text kind "$f"
    kind=${kind#*$'\n# expect: '}; kind=${kind%%$'\n'*}
    conf_text actual "$CONF_DIR/out"
    conf_text last "$CONF_DIR/err"
    last=${last##*$'\n'}
    case "$last" in
        "$kind:"*|"$kind")
            if [ "$CONF_RC" = 1 ] && [ "$actual" = "$expected" ]; then
                pass "fails with $kind: $name ($label)"
            else
                fail "fails with $kind: $name ($label)" "exit code $CONF_RC (expected 1)
stdout: $actual"
            fi
            if [ -f "${f%.omg}.traceback" ]; then
                frames=$(conf_frames < "$CONF_DIR/err")
                conf_text marked "${f%.omg}.traceback"
                if [ "$frames" = "$marked" ]; then
                    pass "traceback positions: $name ($label)"
                else
                    fail "traceback positions: $name ($label)" "$(diff <(echo "$marked") <(echo "$frames"))"
                fi
            fi ;;
        *)
            fail "fails with $kind: $name ($label)" "exit code $CONF_RC
stdout: $actual
last line of stderr: $last" ;;
    esac
}

# conformance_backend BACKEND LABEL: the whole corpus on one backend.
conformance_backend() {
    local f
    for f in tests/conformance/*.omg tests/conformance/fail/*.omg; do
        conformance_program "$1" "$2" "$f"
    done
}

# run_many LIST [FOLDER]: runs the programs in a list (tests/run_many.omg says how it is written), several at a time, by
# one program: hundreds of small ones that a shell starts take ten times as long on Windows.
run_many() { "$OMG_NATIVE" tests/run_many.omg "$1" "$(test_jobs)" "${OMG_TEST_LIMIT:-600}" ${2:+"$2"} || fail "$1 is run"; }

# run_of FOLDER: what it said is looked at next. Sets CONF_DIR and CONF_RC, and says how long it took.
run_of() {
    local seconds=0
    CONF_DIR="$1" CONF_RC="none"
    [ ! -e "$1/code" ] || read -r CONF_RC seconds < "$1/code"
    CHECK_AT=$((SECONDS - seconds))
}

# not_as_expected FOLDER FILE...: a line for each of these programs of the corpus that said anything else than it should,
# also on stderr. FOLDER has a folder for each, by its name.
not_as_expected() {
    local all="$1" f name expected actual errors
    shift
    for f in "$@"; do
        name=${f##*/} name=${name%.omg}
        run_of "$all/$name"
        conf_text expected "${f%.omg}.expected"
        actual="" errors="nothing ran"
        [ ! -e "$CONF_DIR/out" ] || conf_text actual "$CONF_DIR/out"
        [ ! -e "$CONF_DIR/err" ] || conf_text errors "$CONF_DIR/err"
        if [ "$CONF_RC" != 0 ] || [ -n "$errors" ] || [ "$actual" != "$expected" ]; then
            echo "$name: exit code $CONF_RC ${errors:0:300}"
        fi
    done
}
