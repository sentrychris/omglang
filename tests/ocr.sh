#!/bin/bash
# Reading scans (tools/ocr).
#
#   1. The reader (tests/ocr/ocr_test.omg): twenty languages, turned pages, columns, bad print,
#      pictures of nothing, networks that are damaged, reading in another process.
#   2. The command ocr, with pages that tests/ocr/make.omg makes, and what other programs find in the
#      PDFs that it writes, where they are installed.
#   3. That the networks are those of Tesseract, and their licence lies beside them.
#
# 2 and 3 on Linux only.
#
# How many letters are wrong on real scans is in tools/ocr/README.md. Those are not here, because not
# everybody may pass them on.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Reading scans (tools/ocr)"

W="$TMPDIR_TEST/ocr"
mkdir -p "$W/parts" "$W/none"
export OMG_FONTS="$REPO_ROOT/tools/draw/fonts" LANG=C.UTF-8
unset LC_ALL LC_MESSAGES LANGUAGE OMG_LANGUAGE

for part in tests/ocr/ocr_test tests/ocr/make tools/ocr/ocr; do
    assert_eq "omg --check finds nothing wrong with $part" "" "$("$OMG_NATIVE" --check "$part.omg" 2>&1)"
done
JOBS=""
for part in tests/ocr/ocr_test tests/ocr/make tools/ocr/ocr; do
    build_for_test "$part.omg" "$W/${part##*/}" > "$W/${part##*/}.build" 2>&1 &
    JOBS="$JOBS $!"
done
for job in $JOBS; do
    if wait "$job"; then pass "a program builds"; else fail "a program builds" "$(tail -n 5 "$W"/*.build)"; fi
done

# At the same time, because each of them takes a while.
JOBS=""
for part in languages pages others; do
    mkdir -p "$W/parts/$part"
    TMPDIR="$W/parts/$part" "$W/ocr_test" $QUICK "$part" > "$W/$part.out" 2>&1 &
    JOBS="$JOBS $!"
done
wait $JOBS
for part in languages pages others; do
    case "$part" in
        languages) name="twenty languages, and which one it is" ;;
        pages) name="turned pages, columns, bad print, where the words are" ;;
        others) name="words behind a picture, another process, damaged networks" ;;
    esac
    summary=$(tr -d '\r' < "$W/$part.out" | sed -n 's/^PASS \[ocr\]: \([0-9]*\/[0-9]*\) checks passed$/\1/p')
    if [ -n "$summary" ]; then pass "$name: $summary checks"; else fail "$name" "$(tail -n 25 "$W/$part.out")"; fi
done

# === The command ============================================================
section "Reading scans: the command"

if [ "$(uname -s)-$(uname -m)" != "Linux-x86_64" ]; then
    echo "  - skipped (Linux only, like the other commands)"
    end_suite
fi

OCR="$W/ocr"
"$W/make" "$W" > "$W/make.out" 2>&1
assert_eq "the pages are there" "all" "$(tail -n 1 "$W/make.out")"
WHALES="Seven whales are in the harbour of Hull. Nobody knows how long they will stay."
flat() { tr -s '\n\t\f ' ' ' | sed 's/ $//'; }

assert_eq "the text of a picture" "$WHALES" "$("$OCR" "$W/en.png" | flat)"
assert_eq "of one that comes from another program" "$WHALES" "$("$OCR" - < "$W/en.jpg" | flat)"
assert_eq "of two, one after the other" "$WHALES Sieben Wale sind im Hafen von Hull. Niemand weiß, wie lange sie bleiben." "$("$OCR" "$W/en.jpg" "$W/de.png" | flat)"
assert_eq "into a file, and what was seen" "ocr: $W/de.png: 2 lines, Deutsch, turned by 180 degrees" "$("$OCR" -o "$W/de.txt" "$W/de.png" 2>&1 | sed 's/, [0-9.]* s$//')"
assert_eq "which is that text" "Sieben Wale sind im Hafen von Hull. Niemand weiß, wie lange sie bleiben." "$(flat < "$W/de.txt")"
assert_eq "nothing is written over" "ocr: $W/de.txt is there already; -f overwrites it" "$("$OCR" -o "$W/de.txt" "$W/en.png" 2>&1)"
assert_eq "unless one wants that" "$WHALES" "$("$OCR" -f -q -o "$W/de.txt" "$W/en.png"; flat < "$W/de.txt")"
assert_contains "where the words are" '"blocks":[[{"text":"Seven whales are in the harbour of' "$("$OCR" -w "$W/en.png")"
assert_eq "the languages" "20 Deutsch" "$("$OCR" -L | grep -c .) $("$OCR" -L | sed -n 's/^de  *//p')"
assert_contains "one that there is not" "there is no language 'tlh'; -L lists them" "$("$OCR" -l tlh "$W/en.png" 2>&1)"
assert_contains "nothing to read" "which picture or document?" "$("$OCR" 2>&1)"
"$OCR" tests/ocr.sh "$W/en.png" > "$W/both.txt" 2> "$W/both.err"
assert_eq "what is no picture does not stop the rest" "1 $WHALES" "$? $(flat < "$W/both.txt")"
assert_eq "and is named" "ocr: tests/ocr.sh: this is no picture and no PDF document that can be read" "$(cat "$W/both.err")"
assert_eq "nor does a file that is not there, or a folder" "1 $WHALES" "$("$OCR" "$W/nobody.png" "$W/parts" "$W/en.png" > "$W/both.txt" 2> "$W/both.err"; echo "$? $(flat < "$W/both.txt")")"
assert_eq "which are named too" "ocr: $W/nobody.png: No such file or directory
ocr: $W/parts: Is a directory" "$(cat "$W/both.err")"

# What is there already is only replaced by all of what was asked for.
echo "my notes" > "$W/notes.txt"
assert_eq "a text stays when something cannot be read" "ocr: $W/nobody.png: No such file or directory
ocr: $W/notes.txt stays as it was, because not everything could be read
1 my notes" "$("$OCR" -q -f -o "$W/notes.txt" "$W/en.png" "$W/nobody.png" 2>&1; echo "$? $(cat "$W/notes.txt")")"
assert_eq "one that is not there has what could be read" "1 $WHALES" "$("$OCR" -q -o "$W/some.txt" "$W/en.png" "$W/nobody.png" 2> /dev/null; echo "$? $(flat < "$W/some.txt")")"
assert_eq "and none is made for nothing" "1 no" "$("$OCR" -q -o "$W/none.txt" "$W/nobody.png" 2> /dev/null; echo "$? $([ -e "$W/none.txt" ] && echo yes || echo no)")"
cp "$W/en.png" "$W/same.png"
assert_eq "a file in the place of what it is read from" "$WHALES" "$("$OCR" -q -f -o "$W/same.png" "$W/same.png"; flat < "$W/same.png")"
assert_eq "a full disk is said" "ocr: /dev/full: No space left on device 1" "$(echo "$("$OCR" -q -f -o /dev/full "$W/en.png" 2>&1; echo $?)" | flat)"

# PDFs
assert_eq "pictures become a PDF" "ocr: $W/en.jpg: 2 lines, English
ocr: $W/de.png: 2 lines, Deutsch, turned by 180 degrees" "$("$OCR" -o "$W/new.pdf" "$W/en.jpg" "$W/de.png" 2>&1 | sed 's/, [0-9.]* s$//')"
assert_eq "a document whose pages are pictures" "$WHALES" "$("$OCR" -p 1 "$W/scan.pdf" | flat)"
assert_eq "gets its words" "0" "$("$OCR" -q -o "$W/words.pdf" "$W/scan.pdf"; echo $?)"
assert_eq "behind what it was, which stays as it is" "same" "$(head -c "$(wc -c < "$W/scan.pdf")" "$W/words.pdf" | cmp - "$W/scan.pdf" && echo same)"
assert_eq "once is enough" "ocr: $W/words.pdf: there was nothing to add" "$("$OCR" -o "$W/again.pdf" "$W/words.pdf" 2>&1)"
assert_eq "then nothing has to be read any more" "$WHALES" "$("$OCR" -p 1 "$W/words.pdf" | flat)"
assert_eq "pages that are not there are said" "ocr: $W/scan.pdf: there is no page 9, only 1 to 2 1
ocr: $W/scan.pdf: there is no page 0, only 1 to 2 1" "$(for n in 9 0; do echo "$("$OCR" -p "$n" "$W/scan.pdf" 2>&1; echo $?)" | flat; echo; done)"

# A document in its own place.
cp "$W/scan.pdf" "$W/own.pdf"
chmod 600 "$W/own.pdf"
assert_eq "a file that cannot be read takes nobody's place" "1 same" "$("$OCR" -q -f -o "$W/own.pdf" /proc/self/mem 2> /dev/null; echo "$? $(cmp "$W/own.pdf" "$W/scan.pdf" && echo same)")"
if command -v strace > /dev/null && strace -o /dev/null true 2> /dev/null; then
    # The disk breaks in the middle of the document.
    assert_eq "nor does one that can only be read in part" "ocr: $W/own.pdf: Input/output error
1 same" "$(strace -o /dev/null -P "$W/own.pdf" -e trace=read -e inject=read:error=EIO:when=3+ "$OCR" -q -f -o "$W/own.pdf" "$W/own.pdf" 2>&1; echo "$? $(cmp "$W/own.pdf" "$W/scan.pdf" && echo same)")"
fi
ln -s own.pdf "$W/link.pdf"
assert_eq "it gets its words through a link, and nobody else may read it" "0 own.pdf -rw------- $WHALES" "$("$OCR" -q -f -o "$W/link.pdf" "$W/link.pdf"; echo "$? $(readlink "$W/link.pdf") $(ls -l "$W/own.pdf" | cut -c1-10) $("$OCR" -p 1 "$W/own.pdf" | flat)")"
assert_eq "nothing is left lying around" "" "$(ls "$W" | grep -E "(own|notes|some|same)\.[a-z]*\.")"
if command -v pdftotext > /dev/null; then
    assert_contains "Poppler finds the words" "$WHALES" "$(pdftotext "$W/new.pdf" - | flat)"
    assert_contains "on a page that was turned too" "Niemand weiß, wie lange sie bleiben." "$(pdftotext "$W/new.pdf" - | flat)"
    assert_contains "and in a document that was there before" "$WHALES" "$(pdftotext "$W/words.pdf" - | flat)"
fi
if command -v qpdf > /dev/null; then
    assert_eq "qpdf finds nothing wrong" "0 0" "$(qpdf --check "$W/new.pdf" > /dev/null 2>&1; echo -n "$? "; qpdf --check "$W/words.pdf" > /dev/null 2>&1; echo $?)"
fi

# === The networks ===========================================================
section "Reading scans: the networks"
assert_eq "a licence, and where they come from" "yes yes" "$(grep -q "Version 2.0, January 2004" tools/ocr/models/LICENSE.txt && echo yes) $(grep -q "tessdata_fast" tools/ocr/models/README.md && echo yes)"
assert_eq "each language has its own, and nothing lies there that no language needs" "" "$(
    { sed -n 's/^ *Language("[^"]*", "\([^"]*\)".*/\1/p; s/^alloc [A-Z]* := Language("[^"]*", "\([^"]*\)".*/\1/p' tools/ocr/languages.omg | sort
      ls tools/ocr/models | sed -n 's/\.traineddata$//p' | sort; } | sort | uniq -u)"
if command -v tesseract > /dev/null; then
    # They are still what Tesseract can read, too.
    assert_contains "Tesseract reads with them" "harbour" "$(tesseract "$W/en.png" - --tessdata-dir tools/ocr/models -l eng 2> /dev/null)"
fi

end_suite
