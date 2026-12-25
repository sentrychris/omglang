#!/bin/bash
# Backups: omg-backup (tools/backup), its window (tools/apps/backup), what the desktop does by
# itself (tools/desktop/shell/backups.omg), and ZIP files (tools/lib/zip.omg).
#
# tests/backup/backup_test.omg saves folders full of random files and gives them back, while
# the disk goes away at every single change, loses its power there, is full or damaged. Python's
# zipfile says what is in the ZIP files, and recover.py, which every backup has with it, has to
# get the same out of one as omg-backup. How it is in a whole machine is checked in
# os-backup.sh.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Backups (tools/backup, tools/apps/backup)"

if [ -n "$OMG_WINDOWS" ]; then
    echo "  (skipped: omg-backup is for systems with permissions and links as on Unix)"
    return 0
fi

BA_W="$TMPDIR_TEST/backup"
mkdir -p "$BA_W/zip"
for file in tools/backup/backup.omg tools/apps/backup/backup.omg; do
    assert_eq "omg --check finds nothing wrong with $file" "" "$("$OMG_NATIVE" --check "$file" 2>&1)"
done
ba_pids=""
for name in tools/backup/backup tests/backup/backup_test tests/backup/zip_test tests/backup/window_test tests/backup/shell_test; do
    build_for_test "$name.omg" "$BA_W/$(basename "$name")" > "$BA_W/$(basename "$name").build" 2>&1 &
    ba_pids="$ba_pids $!"
done
wait $ba_pids
for name in backup backup_test zip_test window_test shell_test; do
    is_executable "$BA_W/$name" && continue
    fail "$name builds" "$(tail -n 5 "$BA_W/$name.build")"
    return 0
done

ba_python=""
python3 -c "import zipfile" 2> /dev/null && ba_python=python

# As many at a time as there are processors, but not more than four.
ba_most=${OMG_TEST_JOBS:-4}
[ "$ba_most" -le 4 ] || ba_most=4
ba_pids=""
ba_n=0
for part in beginning power_beginning cut_save cut_clean power_save power_clean damaged versions many moving full doubtful careful choosing which $ba_python; do
    "$BA_W/backup_test" "$BA_W/$part" 1 "$part" $QUICK > "$BA_W/$part.out" 2>&1 &
    ba_pids="$ba_pids $!"
    ba_n=$((ba_n + 1))
    if [ $((ba_n % ba_most)) = 0 ]; then
        wait $ba_pids
        ba_pids=""
    fi
done
[ -z "$ba_pids" ] || wait $ba_pids
ba_says() { assert_eq "$2" "PASS" "$(cat "$BA_W/$1.out")"; }
ba_says versions "eight versions of a folder come back, also when others were forgotten"
ba_says many "forty small versions become one file"
ba_says beginning "the disk goes away at every change while the first version is made"
ba_says power_beginning "or loses its power there"
ba_says cut_save "the disk goes away at every change while something is saved"
ba_says power_save "or loses its power there"
ba_says cut_clean "the disk goes away at every change while room is made"
ba_says power_clean "or loses its power there"
ba_says damaged "damaged backups: nothing wrong comes back, and the next version is whole"
ba_says moving "files that change while they are read"
ba_says full "a disk that gets full, when something is saved and when it is given back"
ba_says doubtful "what is damaged stays while it may be needed, and nothing goes that nobody can be sure of"
[ -z "$ba_python" ] || ba_says python "recover.py gets the same out, with few files open"
ba_says careful "files that are different now, and lists that were made to do harm"
ba_says choosing "which files, and names that are no text"
ba_says which "which versions are forgotten"

# --- the window and the desktop ---
mkdir -p "$BA_W/window/home" "$BA_W/shell/bin" "$BA_W/shell/home"
echo x > "$BA_W/shell/home/x"
cp "$BA_W/backup" "$BA_W/shell/bin/omg-backup"
assert_eq "the window" "PASS" "$(env -u OMG_SCALE -u OMG_THEME OMG_FONTS=tools/draw/fonts HOME="$BA_W/window/home" XDG_CONFIG_HOME="$BA_W/window/config" XDG_RUNTIME_DIR="$BA_W" \
    "$BA_W/window_test" "$BA_W/window" 2>&1 | sed '$s/^PASS .*/PASS/')"
assert_eq "a backup by itself when the disk is plugged in, and every hour" "PASS" "$(PATH="$BA_W/shell/bin:$PATH" HOME="$BA_W/shell/home" XDG_CONFIG_HOME="$BA_W/shell/config" XDG_RUNTIME_DIR="$BA_W" \
    "$BA_W/shell_test" "$BA_W/shell" 2>&1 | sed '$s/^PASS .*/PASS/')"

# --- ZIP files ---
if [ -n "$ba_python" ]; then
    ba_wrong="" ba_lost=""
    for i in 1 2 3 4 5 6; do
        "$BA_W/zip_test" make "$BA_W/zip/$i" $i > "$BA_W/zip/$i.said"
        python3 tests/backup/zip.py "$BA_W/zip/$i" 2>&1 | cmp -s - "$BA_W/zip/$i.said" || ba_wrong="$ba_wrong $i"
        # Without its last 100 bytes.
        head -c $(($(wc -c < "$BA_W/zip/$i") - 100)) "$BA_W/zip/$i" > "$BA_W/zip/$i.short"
        "$BA_W/zip_test" list "$BA_W/zip/$i.short" 2>&1 | cmp -s - <(sed 's/ [0-7]*$/ 0/' "$BA_W/zip/$i.said") || ba_lost="$ba_lost $i"
    done
    assert_eq "Python reads our ZIP files" "" "$ba_wrong"
    assert_eq "without the list at the end everything is found" "" "$ba_lost"
else
    echo "  (skipped: ZIP files need python3 to say what is in them)"
fi

# --- the command ---
BA_F="$BA_W/files"
BA_B="$BA_W/stick/backup"
mkdir -p "$BA_F/docs/deep" "$BA_F/.cache" "$BA_W/stick" "$BA_W/run"
cp docs/*.md "$BA_F/docs/"
cp -r docs/adr "$BA_F/docs/deep/"
head -c 3000000 /dev/urandom > "$BA_F/photo"
cp "$BA_F/photo" "$BA_W/photo"
echo cache > "$BA_F/.cache/x"
ln -s docs/README.md "$BA_F/link"
chmod 600 "$BA_F/photo"
mkfifo "$BA_F/pipe"
# A lock of its own, and dates that do not depend on where this is.
omg_backup() { XDG_RUNTIME_DIR="$BA_W/run" TZ=UTC "$BA_W/backup" "$@" 2>&1; }
ba_first=$(cd "$BA_F" && find . -type f ! -path './.cache/*' | wc -l | tr -d ' ')
assert_contains "the first version" "Version 1: $ba_first files, " "$(omg_backup save "$BA_B" "$BA_F")"
cp -R "$BA_F/docs" "$BA_W/docs"
rm "$BA_F/photo"
echo hello > "$BA_F/new"
assert_contains "a second one, of the same folder" "Version 2: $ba_first files, " "$(omg_backup save "$BA_B")"
assert_eq "it took next to nothing" "yes" "$([ "$(du -sk "$BA_B/pieces/00000002.zip" | cut -f1)" -lt 100 ] && echo yes)"
assert_contains "a file that is gone, from the last version that has it" "From version 1, of " "$(omg_backup restore "$BA_B" "$BA_F/photo")"
assert_eq "it is the same, and nobody else may read it" "same 600" "$(cmp "$BA_W/photo" "$BA_F/photo" && echo same) $(ls -l "$BA_F/photo" | sed 's/^-rw-------.*/600/')"
echo mine > "$BA_F/photo"
ba_out=$(omg_backup restore "$BA_B" "$BA_F/photo"; echo "exit $?")
assert_contains "one that is different now stays" "exit 1" "$ba_out"
assert_eq "as it is" "mine" "$(cat "$BA_F/photo")"
omg_backup restore "$BA_B" "$BA_F/photo" --replace > /dev/null
assert_eq "unless the user says so" "same" "$(cmp "$BA_W/photo" "$BA_F/photo" && echo same)"
omg_backup restore "$BA_B" --version 1 --to "$BA_W/out" > /dev/null
assert_eq "all of version 1" "Only in $BA_F: .cache
Only in $BA_F: new
Only in $BA_F: pipe" "$(diff -r "$BA_F" "$BA_W/out/files" 2>&1 | sed 's/^Only in \(.*\): /Only in \1: /' | grep -v '^File .* is a fifo')"
assert_eq "check finds everything" "2 versions, exit 0" "$(omg_backup check "$BA_B" | sed 's/, .*and everything can be read\.$/,/' | tr '\n' ' ')exit $?"
if [ -n "$ba_python" ]; then
    assert_contains "recover.py, without omg-backup" "The files are in " "$(python3 "$BA_B/recover.py" "$BA_W/recovered" 1 2>&1)"
    assert_eq "gets the same out of it" "" "$(diff -r "$BA_W/out/files" "$BA_W/recovered$BA_F" 2>&1)"
fi

# A piece that is damaged. Whoever has just found that out by restoring gets it saved again.
cp "$BA_F/photo" "$BA_W/photo"
printf 'damage' | dd of="$BA_B/pieces/00000001.zip" bs=1 seek=1000000 conv=notrunc 2> /dev/null
assert_contains "a file that is damaged in the backup" "a piece of it is damaged or missing" "$(omg_backup restore "$BA_B" "$BA_F/photo" --version 1 --to "$BA_W/hurt")"
omg_backup save "$BA_B" > /dev/null
assert_contains "is saved again, as it is still here" "and everything can be read." "$(omg_backup check "$BA_B")"
omg_backup forget "$BA_B" 3 > /dev/null

assert_contains "what a file was in each version" "last changed" "$(omg_backup list "$BA_B" "$BA_F/photo")"
assert_contains "what is in a folder" "deep/" "$(omg_backup list "$BA_B" "$BA_F/docs")"
# Its photo, and the piece of it that was saved again.
assert_contains "forgetting the first version makes room" "It is gone, and 4.0 MB are free again." "$(omg_backup forget "$BA_B" 1)"
assert_eq "only the second is there" "1" "$(omg_backup list "$BA_B" | wc -l | tr -d ' ')"
assert_contains "what is no backup" "there is no backup in $BA_F" "$(omg_backup list "$BA_F")"
assert_contains "a directory with something else in it" "is not empty, and no backup" "$(omg_backup save "$BA_F/docs" "$BA_F")"

# What nobody may look at. Root may look at everything.
if [ "$(id -u)" != 0 ]; then
    mkdir "$BA_F/closed"
    echo x > "$BA_F/closed/x"
    chmod 644 "$BA_F/closed"
    assert_contains "files that cannot be looked at are named" "$BA_F/closed/x: permission denied" "$(omg_backup save "$BA_W/stick/closed" "$BA_F")"
    chmod 755 "$BA_F/closed"
    rm -r "$BA_F/closed"
fi

# What others do with it at the same time. A program is known by its number and by when it began.
ba_life() { echo "$1$([ -r "/proc/$1/stat" ] && sed 's/.*) //' "/proc/$1/stat" | cut -d ' ' -f 20 | sed 's/^/ /')"; }
ba_mark="$BA_W/run/omg-backup-$(printf '%s' "$BA_B" | { sha256sum 2> /dev/null || shasum -a 256; } | cut -c 1-16)"
ln -s "$(ba_life $$)" "$ba_mark-save-1"
assert_contains "two at the same time" "somebody is saving to this backup already" "$(omg_backup save "$BA_B")"
rm "$ba_mark-save-1"
ln -s "$(ba_life $$)" "$ba_mark-read-1"
assert_contains "saving while somebody gets files out of it" "Version 3: " "$(omg_backup save "$BA_B")"
assert_contains "but nothing is removed then" "somebody is getting files out of this backup just now" "$(omg_backup forget "$BA_B" 2)"
rm "$ba_mark-read-1"
sleep 100 &
ba_pid=$!
ln -s "$(ba_life $ba_pid)" "$ba_mark-remove-1"
omg_backup restore "$BA_B" --to "$BA_W/waits" > "$BA_W/waits.out" &
ba_reader=$!
sleep 0.5
assert_eq "whoever wants files waits while something is removed" "" "$(cat "$BA_W/waits.out")"
kill $ba_pid
wait $ba_pid 2> /dev/null
wait $ba_reader
assert_contains "and gets them after that" "files are back" "$(cat "$BA_W/waits.out")"
if [ -r /proc/$$/stat ]; then
    ln -s "$$ 1" "$ba_mark-save-1"
    ln -s "$$ 1" "$ba_mark-read-1"
    assert_contains "marks that a crash left, and whose number another program has now" "It is gone, " "$(omg_backup forget "$BA_B" 2)"
fi
assert_eq "no marks are left" "" "$(ls "$BA_W/run")"

# Killed at any moment, again and again: what was there is there, and the next one works.
ba_all=""
for i in 1 2 3 4 5 6 7 8 9 10 11 12; do
    head -c 2000000 /dev/urandom > "$BA_F/new"
    XDG_RUNTIME_DIR="$BA_W/run" "$BA_W/backup" save "$BA_B" > /dev/null 2>&1 &
    ba_pid=$!
    sleep "0.$(printf %02d $((RANDOM % 25)))"
    kill -KILL $ba_pid 2> /dev/null
    wait $ba_pid 2> /dev/null
    omg_backup check "$BA_B" > "$BA_W/check" || ba_all="$ba_all $i: $(cat "$BA_W/check")"
done
assert_eq "killed twelve times while it saves: every version is whole" "" "$ba_all"
cp "$BA_F/new" "$BA_W/new"
assert_contains "and the next one works" " files, " "$(omg_backup save "$BA_B")"
rm "$BA_F/new"
omg_backup restore "$BA_B" "$BA_F/new" > /dev/null
assert_eq "and gives back the last file" "same" "$(cmp "$BA_W/new" "$BA_F/new" && echo same)"
