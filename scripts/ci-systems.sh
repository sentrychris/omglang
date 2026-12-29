#!/bin/bash
# What does a change have to be tested with? Reads the names of the changed files, one to a
# line, and prints what .github/workflows/ci.yml needs to know:
#
#   level=language                              which of the three below it is
#   list=[{"os": ..., "suites": ..., "part": ...}, ...]   machines, and what each of them runs:
#                                               tests/run.sh SUITES --part PART
#   boots=[{"name": ..., ...}, ...]             machines that start OMG OS in QEMU
#   others=true                                 the jobs that run once: bin/ against its source, the
#                                               sanitizers, the toolchain on its own, VS Code
#
# The levels:
#
#   language   Only the language, its library and toolchain, with their tests and pages. The suites
#              for the language run on every system. The 80 suites for the programs written in it
#              take most of the time and run on Linux only. OMG OS starts: omg and std/ are on
#              its disk, so a change to them always changes it.
#   some       Only pages, or OMG OS: an x86-64 image that the Linux jobs build and start. No check
#              reads them any differently on macOS or on ARM, and macOS machines are scarce: a
#              job can wait a quarter of an hour for one and then be given up.
#   all        Everything else, a file that nobody has thought of here, and no files at all.
#
# What a level leaves out is made up for on main, right after the merge, and no release is
# made from a commit where it has not passed (.github/workflows/release.yml). `language` is as much
# as Chris has allowed for that, on 2026-12-29: docs/adr/0094-the-language-is-tested-first.md.
# To leave out more, or to add files that are no part of the language, needs a person's yes.
#
# Usage: git diff --name-only BASE HEAD | scripts/ci-systems.sh
#        scripts/ci-systems.sh --rest LEVEL    what is left to do for files that passed that
#        scripts/ci-systems.sh --covers A B    is all of level B in level A?
set -u

join() { local IFS=,; echo "[$*]"; }

# machines <system> <how many> <suites>: that many share them on it.
machines() {
    local i
    for ((i = 1; i <= $2; i++)); do
        LIST+=("{\"os\": \"$1\", \"suites\": \"$3\", \"part\": \"$i/$2\"}")
    done
}

# Four computers share the machines of OMG OS. Some of GitHub's are half as fast as others, and
# one of those did not get through all of it when there were two.
boot() { BOOTS+=("{\"name\": \"$1\", \"logs\": \"$2\", \"boot\": \"$3\", \"suites\": \"$4\"}"); }
boots() {
    local whole="handheld-card os-arm os-system os-unix os-develop os-install os-sticks os-stick os-backup os-check os-self os-net os-ssh os-processors"
    boot "OMG-OS boots (QEMU), 1/2" os-boot-1 1/2 "os-boot"
    boot "OMG-OS boots (QEMU), 2/2" os-boot-2 2/2 "os os-boot"
    boot "OMG OS with its programs (QEMU), 1/2" os-programs-1 "" "--part 1/2 $whole"
    boot "OMG OS with its programs (QEMU), 2/2" os-programs-2 "" "--part 2/2 $whole"
}

LIST=() BOOTS=() OTHERS=true
case "${1:-}" in
    --rest)
        level=all OTHERS=false
        case "${2:-}" in
            all) ;;
            some)
                machines ubuntu-24.04-arm 2 everything
                machines macos-latest 2 everything
                ;;
            language)
                machines windows-latest 2 programs
                machines ubuntu-24.04-arm 1 programs
                machines macos-latest 1 programs
                ;;
            *) exec "$0" < /dev/null ;;
        esac
        ;;
    --covers)
        case "${2:-} ${3:-}" in
            "all "* | "some some" | "language language") exit 0 ;;
        esac
        exit 1
        ;;
    *)
        tests="$(dirname "$0")/../tests"
        language="" os="" else="" seen=""
        while IFS= read -r file; do
            [ -n "$file" ] || continue
            seen=1
            case "$file" in
                # These go with anything: pages, and what has checks of its own on Linux and Windows.
                *.md|LICENSE|_config.yml|benchmarks/*|vscode/*|web/*) ;;
                tools/os/*|tests/os.sh|tests/os/*|tests/os-*|tests/fixtures/os/*) os=1 ;;
                src/*|bin/*|std/*|docs/*|examples/*) language=1 ;;
                # The language server and the package manager, which have their suites among those
                # for the language.
                tools/lsp/*|tools/pkg/*) language=1 ;;
                scripts/build.sh|scripts/build.ps1|scripts/build-web.sh|scripts/check-bin.sh|scripts/sources-hash.sh) language=1 ;;
                tests/smoke/*) language=1 ;;
                # What runs the tests, and this rule, is tested with everything: it is on no list here.
                tests/run.sh|tests/lib.sh|tests/seconds.txt) else=1 ;;
                tests/*)
                    # tests/kinds.sh and tests/kinds/...: is there such a suite, and is it one for the language?
                    suite=${file#tests/} suite=${suite%%/*} suite=${suite%.sh}
                    if [ -f "$tests/$suite.sh" ] &&
                        [ "$("$tests/run.sh" --group "$suite")" = language ]; then language=1; else else=1; fi
                    ;;
                *) else=1 ;;
            esac
            # Read the rest, or git gets a broken pipe when the list is long.
            if [ -n "$else" ]; then cat > /dev/null; break; fi
        done
        if [ -z "$seen" ] || [ -n "$else" ] || [ "$os$language" = 11 ]; then level=all
        elif [ -n "$language" ]; then level=language
        else level=some
        fi
        ;;
esac

if [ "${1:-}" != --rest ]; then
    case "$level" in
        language)
            machines ubuntu-latest 2 language
            machines ubuntu-latest 2 programs
            machines windows-latest 2 language
            machines ubuntu-24.04-arm 2 language
            machines macos-latest 1 language
            boots
            ;;
        *)
            machines ubuntu-latest 3 everything
            machines windows-latest 3 everything
            if [ "$level" = all ]; then
                machines ubuntu-24.04-arm 2 everything
                machines macos-latest 2 everything
            fi
            boots
            ;;
    esac
fi
echo "level=$level"
echo "list=$(join ${LIST[@]+"${LIST[@]}"})"
echo "boots=$(join ${BOOTS[@]+"${BOOTS[@]}"})"
echo "others=$OTHERS"
