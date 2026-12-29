#!/bin/bash
# Users of OMG OS: who there is, passwords, the login service and the
# login screen (tools/lib/users.omg, tools/login).
#
#   crypt    passwords against what OpenSSL makes of them (crypt.txt)
#   files    /etc/passwd, /etc/group and /etc/shadow in a directory
#   service  requests to the login service, with stand-ins for the window
#            server, the login screen and the shell that say what is in
#            greeter-N.txt and shell-N.txt
#   guest    a system that was started from a stick for a try logs in by itself
#   screen   the real ones: a new system, its first user, who adds
#            somebody in the settings, and that one logs in
#
# Everything runs as whoever runs the tests, below a directory of its own.
# That programs get another user is tested on OMG OS (tests/os-system.sh).
# Linux only.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

LG="$TMPDIR_TEST/login"

section "Users and logging in (tools/login)"

if ! omg_linux; then
    echo "  - skipped (Linux only)"
    end_suite
fi

mkdir -p "$LG/bin" "$LG/files" "$LG/service/bin" "$LG/screen/bin"
export OMG_FONTS="$REPO_ROOT/tools/draw/fonts" TZ=UTC
# The host's sound server would add a Volume button to the bar.
unset XDG_CONFIG_HOME LANG OMG_LOGIN OMG_POWER PULSE_SERVER

for part in tools/login/login tools/login/greeter; do
    assert_eq "omg --check finds nothing wrong in $part" "" "$("$OMG_NATIVE" --check "$part.omg" 2>&1)"
done

# The time of day jumps when the clock is set, which happens while a computer starts.
assert_eq "the login waits by a clock that nobody sets" "" "$(grep -n 'time_ms()' tools/login/login.omg)"

# lg_build <name> <source> [option]
lg_build() {
    "$OMG_NATIVE" --build ${3:-} "$2" "$LG/bin/$1" > "$LG/$1.log" 2>&1 || cat "$LG/$1.log"
}
assert_eq "all programs build" "" "$(
    lg_build users_test tests/login/users_test.omg &
    lg_build ours_test tests/login/ours_test.omg &
    lg_build asker tests/login/asker.omg &
    lg_build power tests/login/power.omg &
    lg_build typist tests/login/typist.omg &
    lg_build piped tests/login/piped.omg &
    lg_build admin tools/unix/admin.omg &
    lg_build passwd tools/unix/passwd.omg &
    lg_build omg-keys tools/keys/keys.omg &
    lg_build omg-login tools/login/login.omg &
    lg_build omg-greeter tools/login/greeter.omg &
    lg_build omg-desktop tools/desktop/server/server.omg &
    lg_build omg-shell tools/desktop/shell/shell.omg &
    lg_build omg-reader tools/desktop/reader/reader.omg &
    lg_build notify-send tools/desktop/notify-send.omg &
    lg_build settings tools/apps/settings/settings.omg &
    lg_build echo tests/desktop/echo.omg &
    wait)"

mkdir "$LG/ours"
assert_eq "a directory for everybody belongs to root, whoever was there first" "when nothing is there: dir 1777
when it is there: dir 1777, 0 put away
a link: dir 1777, 1 put away, what it leads to is still dir 755
a file: dir 1777, 2 put away
a directory of somebody else: dir 1777 with 0 files, 3 put away" "$("$LG/bin/ours_test" "$LG/ours" 2>&1)"

# lg_same <file> <what>
lg_same() {
    assert_eq "$2" "$(cat "tests/login/$1.expected")" "$(cat "$LG/$1.out")"
}

# lg_wrapper <directory> <program>, with what it does as input
lg_wrapper() {
    { echo '#!/bin/bash'; cat; } > "$1/bin/$2"
    chmod +x "$1/bin/$2"
}

# lg_login <directory> <display>: the login service, until everything that
# was prepared has happened
lg_login() {
    # Bash lets it ignore Ctrl-C, and with it all that people start.
    (trap - INT QUIT
    exec "$LG/bin/omg-login" --root "$1/root" --same-user --bin "$1/bin" --display "$2") > "$1/log" 2>&1 &
    local pid=$! i
    for ((i = 0; i < 1000; i++)); do
        [ -e "$1/done" ] && break
        kill -0 $pid 2>/dev/null || break
        sleep 0.1
    done
    kill $pid 2>/dev/null
    for ((i = 0; i < 100; i++)); do
        kill -0 $pid 2>/dev/null || break
        sleep 0.1
    done
    kill -9 $pid 2>/dev/null
    wait $pid
    echo "ended with $?" >> "$1/log"
}

# lg_next <directory> <name>: how often this program was started before
cat > "$LG/next" <<'EOF'
n=$(($(cat "$1/count-$2" 2>/dev/null || echo 0) + 1))
echo $n > "$1/count-$2"
echo $n
EOF

# --- the service, with stand-ins ---

lg_wrapper "$LG/service" omg-desktop <<EOF
mkdir -p "\$XDG_RUNTIME_DIR/omg-desktop"
echo secret > "\$XDG_RUNTIME_DIR/omg-desktop/display-\$3"
exec sleep 100
EOF
for name in greeter shell; do
    lg_wrapper "$LG/service" "omg-$name" <<EOF
n=\$(bash "$LG/next" "$LG/service" $name)
[ $name\$n = greeter1 ] || [ $name = shell ] || bash "$LG/service/bin/dead" \$PPID >> "$LG/service/dead"
echo "$name \$n: \$USER \$HOME \$XDG_RUNTIME_DIR \$DISPLAY \$XAUTHORITY \$PWD"
[ -f "tests/login/$name-\$n.txt" ] || cd "$REPO_ROOT"
[ -f "tests/login/$name-\$n.txt" ] || { touch "$LG/service/done"; exec sleep 100; }
[ -f "tests/login/$name-\$n.sh" ] && PATH="$LG/bin:\$PATH" bash "tests/login/$name-\$n.sh" 2>&1
exec "$LG/bin/asker" "tests/login/$name-\$n.txt"
EOF
done

cp "$LG/bin/omg-keys" "$LG/service/bin/"
# When somebody has logged out, the program with their passwords has ended, and somebody has
# asked for its exit code.
cat >> "$LG/service/bin/dead" <<'EOF'
for i in $(seq 50); do
    left=$(cat /proc/[0-9]*/stat 2> /dev/null | grep -c "(omg-keys) . $1 ")
    [ "$left" = 0 ] && break
    sleep 0.1
done
echo "$left"
EOF

# It is started for somebody who has not said their password, and gets no words of theirs.
lg_wrapper "$LG/service" omg-sticks <<EOF
echo "\$USER \$*" >> "$LG/service/sticks"
cat > /dev/null
EOF

# The disk of this system is encrypted. Of one that is not, it says nothing (the guest below).
for name in service guest; do
    mkdir -p "$LG/$name/bin" "$LG/$name/root/proc"
    lg_wrapper "$LG/$name" omg-disk <<EOF
echo "\$*" >> "$LG/$name/disk"
EOF
done
echo "crypt0 sda3 32768 409600" > "$LG/service/root/proc/crypt"
: > "$LG/guest/root/proc/crypt"

# --- a system from a stick, for a try (tools/os/stick) ---

mkdir -p "$LG/guest/bin" "$LG/guest/root/proc"
echo "cpus=1 guest=007 sound=off" > "$LG/guest/root/proc/cmdline"
cp "$LG/service/bin/omg-desktop" "$LG/service/bin/omg-sticks" "$LG/guest/bin/"
lg_wrapper "$LG/guest" omg-greeter <<< "echo \"somebody is asked who they are\"; touch '$LG/guest/done'; exec sleep 100"
lg_wrapper "$LG/guest" omg-shell <<EOF
echo "shell: \$USER \${HOME#$LG}, \$OMG_SESSION"
[ "\$(bash "$LG/next" "$LG/guest" shell)" = 1 ] && exit 3
"$LG/bin/power" "$LG/guest/bar" guest
touch "$LG/guest/done"
exec sleep 100
EOF

# --- and with the real programs ---

lg_wrapper "$LG/screen" omg-desktop <<EOF
n=\$(bash "$LG/next" "$LG/screen" desktop)
[ -f "$REPO_ROOT/tests/login/desk-\$n.script" ] || { touch "$LG/screen/done"; exec sleep 100; }
sed -e "s|SAID|$LG/screen/said|; s|BAR|$LG/screen/bar|; s|BIN|$LG/bin|; s|PASSWD|$LG/screen/root/etc/passwd|; s|LOCKED|$LG/screen/locked-linus-locked|; s|HEARD|$LG/screen/heard-\$n|; s|TYPED|$LG/screen/typed|; s|CELLS|$LG/screen/cells|" "$REPO_ROOT/tests/login/desk-\$n.script" > "$LG/screen/script-\$n"
rm -f "$LG/screen/said" "$LG/screen/bar"
if [ "\$n" = 6 ]; then
    rm -f "$LG/screen/locked-linus-locked"
    "$LG/bin/power" "$LG/screen/bar" startup || exit 1
fi
exec "$LG/bin/omg-desktop" --display "\$3" --script "$LG/screen/script-\$n" --reader "$LG/bin/omg-reader --log $LG/screen/heard-\$n" "\${@:4}"
EOF
lg_wrapper "$LG/screen" omg-greeter <<< "exec '$LG/bin/omg-greeter' --outline '$LG/screen/said'"
lg_wrapper "$LG/screen" omg-shell <<< "XDG_DATA_DIRS=/nowhere XDG_CONFIG_DIRS=/nowhere OMG_OUTLINE='$LG/screen/locked' exec '$LG/bin/omg-shell' --outline '$LG/screen/bar'"
# The program that has locked the screen, and no other, ends in the middle.
cat > "$LG/bin/crash" <<EOF
#!/bin/bash
rm -f "$LG/screen/locked-linus-locked"
for p in /proc/[0-9]*; do
    [ "\$(readlink \$p/exe)" = "$LG/bin/omg-greeter" ] && grep -q -e --lock "\$p/cmdline" && kill -9 "\${p#/proc/}"
done
EOF
cat > "$LG/bin/russian" <<EOF
#!/bin/bash
mkdir -p "$LG/screen/root/home/linus/.config/omg"
cd "$LG/screen/root/home/linus/.config/omg" || exit
echo 'layout = "ru"' > new
mv new desktop.toml
EOF
# The picture of a Braille display, for which the reader runs without its voice.
cat > "$LG/bin/fingers" <<EOF
#!/bin/bash
echo 'braille_view = true' >> "$LG/screen/root/etc/login/omg/desktop.toml"
EOF
cat > "$LG/bin/omg-braille-view" <<EOF
#!/bin/bash
echo "a picture" > "$LG/screen/cells"
exec cat
EOF
chmod +x "$LG/bin/crash" "$LG/bin/russian" "$LG/bin/fingers" "$LG/bin/omg-braille-view"

# The firmware of the computer, in files.
for name in service screen; do
    mkdir -p "$LG/$name/root/sys/firmware/efi/efivars"
    "$LG/bin/users_test" firmware "$LG/$name/root"
done

# Displays that nobody else has, also when the tests run twice at once.
lg_display=$((200 + $$ % 700))
(
    "$LG/bin/users_test" crypt tests/login/crypt.txt > "$LG/crypt.out" 2>&1 &
    "$LG/bin/users_test" files "$LG/files" > "$LG/files.out" 2>&1 &
    lg_login "$LG/service" $lg_display &
    lg_login "$LG/screen" $((lg_display + 1)) &
    lg_login "$LG/guest" $((lg_display + 2)) &
    wait
)
for name in service screen; do
    # The second person has 1001, or 1002 where that is who runs the tests:
    # the number of whoever owns a directory in /home is not given away.
    lg_uid=$(sed -n 's/^linus:x:\([0-9]*\):.*/\1/p' "$LG/$name/root/etc/passwd")
    desktop_log "$LG/$name/log" |
        sed -E -e "s|/run/user/${lg_uid:-1001}|/run/user/1001|g" -e "s|$LG/$name|DIR|g; s|$REPO_ROOT|REPO|g; s|display-$lg_display|display-N|; s| :$lg_display | :N |" \
        -e 's/(button|text) "([A-Z][a-z]+, [0-9]+ [A-Z][a-z]+   )?[0-9]{2}:[0-9]{2}"/\1 "TIME"/' > "$LG/$name.out"
done

lg_same crypt "passwords are kept as Linux keeps them"
lg_same files "people and groups are added, changed and removed"
assert_eq "nobody else can read the passwords" "600 644 644" \
    "$(cd "$LG/files/etc" && stat -c %a shadow passwd group | tr '\n' ' ' | sed 's/ $//')"
assert_eq "and the files of Windows, Linux and Macs on the computer's own disks" \
    '[{name: "nvme0n1p3", system: "Windows", encrypted: false, size: 536870912000}, {name: "nvme0n1p4", system: "backup", encrypted: false, size: 21474836480}, {name: "sdb", system: "Linux", encrypted: false, size: 1073741824000}, {name: "sde", system: "Windows", encrypted: true, size: 1073741824000}, {name: "sdf", system: "Linux", encrypted: true, size: 1073741824000}, {name: "sdg", system: "Linux", encrypted: false, size: 1073741824000}, {name: "sdh", system: "fedora", encrypted: false, size: 1073741824000}, {name: "sdi", system: "rocky", encrypted: false, size: 1073741824000}, {name: "sdj", system: "macOS", encrypted: false, size: 1073741824000}, {name: "sdk", system: "macOS", encrypted: false, size: 1073741824000}, {name: "sdl", system: "macOS", encrypted: false, size: 1073741824000}]
11 of them closed again' "$("$LG/bin/users_test" disks 2>&1)"
assert_eq "it finds the sticks that are plugged in" '["/media/MY STICK", "/media/back\\slash", "/media/LARGE"]' "$("$LG/bin/users_test" sticks 2>&1)"
lg_same service "the service does what it may do, and nothing else"
assert_eq "what had their passwords is gone when they are" "0" "$(sort -u "$LG/service/dead")"
assert_eq "and writes the files that it was asked to" "$(printf 'address 10.0.0.5/24\nlayout = "fr"\nlanguage = ""\nlayout = "fr"')" \
    "$(cd "$LG/service/root" && cat etc/network etc/login/omg/desktop.toml home/ada/.config/omg/desktop.toml)"
assert_eq "what asks for the password of the disk is told the language, once for each" "--language ar
--language en" "$(cat "$LG/service/disk" "$LG/guest/disk" 2>/dev/null)"
assert_eq "somebody restarts the computer" '{"do":"reboot"}' "$(cat "$LG/service/init" 2>&1)"
assert_eq "and the firmware starts Windows then, once" "07 00 00 00 01 00" \
    "$(od -An -tx1 "$LG/service/root/sys/firmware/efi/efivars/BootNext-8be4df61-93ca-11d2-aa0d-00e098032b8c" | sed 's/^ *//')"
assert_eq "nobody needs a password for USB sticks" "root --talk --for 1000:1000" "$(cat "$LG/service/sticks" 2>&1)"
assert_eq "a system from a stick has a guest, who is logged in at once" "shell: guest /guest/root/home/guest, first" "$(grep "shell:\|asked" "$LG/guest/log" | head -n 1)"
assert_eq "a shell that has crashed knows that it is not the first" "shell: guest /guest/root/home/guest, again" "$(grep "shell:\|asked" "$LG/guest/log" | sed 1d)"
assert_contains "without a password" "guest::" "$(cat "$LG/guest/root/etc/shadow")"
assert_eq "the guest can sleep without a password to unlock the screen" "guest ready" "$(cat "$LG/guest/bar.guest" 2>&1)"
lg_same screen "a new system asks who uses it, and lets them in"
assert_eq "the desktop sleeps only after locking and can do it again after a restart of the service" \
    "menu ready
locked ready
lid ready" "$(cat "$LG/screen/bar.menu" "$LG/screen/bar.locked" "$LG/screen/bar.lid" 2>&1)"
assert_eq "a Braille display at the login screen turns no voice on" "reader = false" \
    "$(grep -h '^reader' "$LG/screen/root/home/linus/.config/omg/desktop.toml" "$LG/screen/root/etc/login/omg/desktop.toml" 2>&1 | sort -u)"
assert_eq "home directories are for their owners" "700 700" \
    "$(stat -c %a "$LG/screen/root/home/"{ada,linus} 2>/dev/null | tr '\n' ' ' | sed 's/ $//')"
