#!/bin/bash
# tests/wifi.sh: wireless networks (tools/wifi), without a radio and without a kernel.
#
# The access points are those of tests/fixtures/wifi/ap.omg, and time only goes on when nothing
# is left to do, so an hour is a second. What the whole system does with an adapter that is
# imitated is in tests/os-wifi.sh. tools/wifi/README.md says what was tried with a real access
# point program.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain
cd "$REPO_ROOT"

WF_W="$TMPDIR_TEST/wifi"
mkdir -p "$WF_W"

section "Wi-Fi: ciphers and keys"

for wf_p in vectors networks strangers apart intel limits serving point; do
    build_for_test "tests/wifi/$wf_p.omg" "$WF_W/$wf_p" > "$WF_W/$wf_p.log" 2>&1 || fail "$wf_p.omg builds" "$(tail -n 5 "$WF_W/$wf_p.log")"
done
build_for_test tools/wifi/wifi.omg "$WF_W/omg-wifi" > "$WF_W/omg-wifi.log" 2>&1 || fail "omg-wifi builds" "$(tail -n 5 "$WF_W/omg-wifi.log")"
while IFS= read -r wf_line; do
    case "${wf_line%$'\r'}" in
        "ok "*) pass "${wf_line#ok }" ;;
        *) fail "a cipher or a key" "$wf_line" ;;
    esac
done < <("$WF_W/vectors" 2>&1)

section "Wi-Fi: the files of makers"

# Their licence is for the unchanged file, and only with its text beside it.
wf_sum() { { sha256sum < "$1" 2> /dev/null || shasum -a 256 < "$1"; } | cut -c 1-64; }
assert_eq "that for the MT7601U is as its maker gave it away" \
    "4511b1d840e22aea2bf5fdca419c91c0d94cbfb291b9ac4f8be6d9100d1a7046" "$(wf_sum tools/wifi/firmware/mt7601u.bin)"
assert_eq "and so is its licence" \
    "8568352b57f3574f9d5b2753cdb7c6e5eb2b79e82fbb9c9ba6566947467ef508" "$(wf_sum tools/wifi/firmware/mt7601u-LICENSE.txt)"
WF_INTEL=tools/wifi/firmware
while read -r wf_is wf_kind; do
    assert_eq "that for Intel's cards, $wf_kind, too" "$wf_is" "$(wf_sum "tools/wifi/firmware/iwlwifi-$wf_kind")"
done << 'END'
6b9013d1c9987042ad6a62e28a8e142c8a1f0348d783176a290be549d8902262 QuZ-a0-jf-b0-77.ucode
8f1b9bb98739a402d8414b7855b2c42256550ede329d06947d0f431f538dde77 QuZ-a0-hr-b0-77.ucode
c7fb1927e212139f866caeea7994b6ca201c28f70164b37add9072a0ba1be131 Qu-b0-jf-b0-77.ucode
5e53c77a19f0cfabe039541bad814f90f47a6fec75ca6e3274610167c25897de Qu-b0-hr-b0-77.ucode
e4a8cd2e56a522187ee151c1ced152a5e705fd9a138423ad202ff75ba4062b43 Qu-c0-jf-b0-77.ucode
71bfd1f64299dcc32a6b3ff068a3b7c189f56a78d9d90add4b79cd463506700e Qu-c0-hr-b0-77.ucode
19db22bb74427b2be3490ea3dcd19f1a4f1821233c9bfdec822be5a10cf8d335 cc-a0-77.ucode
c86038dcddaeb00451df4629728aee23d3050f5a8bf0b8f6f185a841210ed1fe ty-a0-gf-a0-89.ucode
1d9aaf7c2d5bae0cf974a2297164b220473e631bee5aca3453cc2a6959743799 ty-a0-gf-a0.pnvm
7423e128e22ee9a6b6b3167de7e1e7977a3f03313d7d928557a1ca7cc30ac019 so-a0-gf-a0-89.ucode
7340883f82bf6151c7494b32c73aefc690817b1fd3f67c39fd54070ac8f30345 so-a0-gf-a0.pnvm
97ecb332b21f2a40fc0b8510a1502a9d5945cca4c5151aaf6662078759fcbf76 so-a0-hr-b0-89.ucode
ae917df64eb5b155cbefff3c147c6f8fa9a30c9ab523fa31782234337be3bad0 so-a0-jf-b0-77.ucode
1a9534cd510417d8902c05083b9c3c4d65b1f8472e276fc4e0ed125fd3e293f1 ma-b0-gf-a0-89.ucode
dde106c5d6f7bf2757de753d84d18be82ad09863f27483deab0e424c2b80ac99 ma-b0-gf-a0.pnvm
9b7e3cd303b98fb7d9a9b0cc28db4ab43facc7255ec6d57a83f1b161082f8cfa ma-b0-hr-b0-89.ucode
END
assert_eq "with its licence" "16d5040c7cf851fc693b7542e20870935b99802533ea1bfd231c377a2305e5c5" "$(wf_sum tools/wifi/firmware/iwlwifi-LICENSE.txt)"

# Each has a clock of its own, so they do not disturb each other.
"$WF_W/networks" "$WF_W/known.json" > "$WF_W/networks.raw" 2>&1 &
"$WF_W/networks" "$WF_W/known-intel.json" --intel "$WF_INTEL" > "$WF_W/networks-intel.raw" 2>&1 &
# With the station as a program of its own, as in the service, it has to be the same.
"$WF_W/networks" "$WF_W/known-apart.json" --apart > "$WF_W/networks-apart.raw" 2>&1 &
"$WF_W/networks" "$WF_W/known-intel-apart.json" --intel "$WF_INTEL" --apart > "$WF_W/networks-intel-apart.raw" 2>&1 &
# And with a newer card, which has two antennas.
"$WF_W/networks" "$WF_W/known-intel-two.json" --intel "$WF_INTEL" --two --apart > "$WF_W/networks-intel-two.raw" 2>&1 &
# Or an AX211, which starts in another way and has a newer program. It says once more than others.
"$WF_W/networks" "$WF_W/known-intel-later.json" --intel "$WF_INTEL" --two --later --apart 2>&1 | grep -v ' s  values for its radio: 2 parts for ' > "$WF_W/networks-intel-later.raw" &
# And with a card that sleeps between beacons, but for a tenth of a second here and there.
"$WF_W/networks" "$WF_W/known-intel-saves.json" --intel "$WF_INTEL" --saves > "$WF_W/networks-intel-saves.raw" 2>&1 &
"$WF_W/apart" "$WF_INTEL" > "$WF_W/apart.raw" 2>&1 &
"$WF_W/strangers" "$WF_INTEL" > "$WF_W/strangers.raw" 2>&1 &
"$WF_W/intel" "$WF_INTEL" > "$WF_W/intel.raw" 2>&1 &
"$WF_W/limits" tests/wifi/limits.aml > "$WF_W/limits.raw" 2>&1 &
wait
# wf_compare <name> [other]: a part of the output for each situation. The other one is a run in which
# the same is expected.
wf_part() { awk -v name="--- $1" '$0 == name { on = 1; next } /^--- / { on = 0 } on' "$2"; }
# Windows has no permissions of this kind, and says 0666 of every file.
wf_said() { tr -d '\r' < "$WF_W/$1.raw" | sed "${OMG_WINDOWS:+s/permissions 438\$/permissions 384/}"; }
wf_compare() {
    local name run="${2:-$1}"
    wf_said "$run" > "$WF_W/$run.out"
    while IFS= read -r name; do
        assert_eq "$name" "$(wf_part "$name" "tests/wifi/$1.expected")" "$(wf_part "$name" "$WF_W/$run.out")"
    done < <(sed -n 's/^--- //p' "tests/wifi/$1.expected")
    assert_eq "and nothing else happens" "" "$(diff <(grep '^---' "tests/wifi/$1.expected") <(grep '^---' "$WF_W/$run.out"))"
}

section "Wi-Fi: into networks, out of them, and back"
wf_compare networks

# Access points and frames that are made for harm.
section "Wi-Fi: strangers nearby"
wf_compare strangers

# The driver for Intel's cards, and a card that looks for networks by itself.
section "Wi-Fi: the same with a card inside the computer"
wf_compare networks-intel
wf_compare intel
wf_compare limits
wf_times() { sed -E 's/^  [0-9]+\.[0-9] s /  a while /' "$@"; }
assert_eq "and while the card sleeps between beacons" "" "$(diff <(wf_times tests/wifi/networks-intel.expected) <(wf_said networks-intel-saves | wf_times))"

# tools/wifi/lib/apart.omg: what reads the frames of strangers has no rights, and what it says is
# not taken for true.
section "Wi-Fi: the same with the station as a program without rights"
wf_compare networks networks-apart
wf_compare networks-intel networks-intel-apart
wf_compare networks-intel networks-intel-two
wf_compare networks-intel networks-intel-later
wf_compare apart

if [ "$(omg_default_target)" != windows-x64 ]; then
section "Wi-Fi: the service and the command"

mkdir -p "$WF_W/root/run"
wf_do() {
    echo "\$ omg-wifi $*"
    (cd "$WF_W" && within 60 ./omg-wifi "$@" --root "$WF_W/root" 2>&1)
}
# wf_until <text>: until the command says that.
wf_until() {
    local i
    for i in $(seq 100); do
        "$WF_W/omg-wifi" --root "$WF_W/root" 2>&1 | grep -q "$1" && return
        sleep 0.1
    done
    echo "it never says: $1"
}
# wf_says <text> <count> [file]: until the service, or who tells it about the computer, has said
# that so many times. Ten seconds are enough: a computer goes to sleep whenever it likes.
wf_says() {
    local i
    for i in $(seq "${wf_patience:-100}"); do
        [ "$(grep -c "$1" "${3:-$WF_W/serving.out}")" -ge "$2" ] && return
        sleep 0.1
    done
    echo "it never says $1 for the $2. time"
}
# A card inside the computer, and what the tables of the computer say about it. Once the service
# for that comes a little later than this one, and once much later. That takes ten seconds,
# beside the others.
wf_inside() {
    local dir="$WF_W/$1" out="$WF_W/$1.out" pid wf_patience=400
    mkdir -p "$dir/run"
    { echo good; head -c 300000 /dev/zero; } > "$dir/adapter.bin"
    touch "$dir/plugged"
    echo '{"limits": {"WRDS": [1, [7, 1]]}}' > "$dir/inside"
    "$WF_W/serving" "$dir" > "$out" 2>&1 &
    pid=$!
    wf_says "$2" 1 "$out"
    touch "$dir/power"
    wf_says "ready" 1 "$out"
    wf_says "^limits" 1 "$out"
    kill "$pid"
    wait "$pid" 2>/dev/null
}
# The part that speaks with networks makes a mistake. It is a program of its own, and the service
# begins again with another one.
wf_root=no
if [ "$(id -u)" = 0 ]; then wf_root=""; elif [ -n "${CI:-}" ] && sudo -n true 2> /dev/null; then wf_root="sudo -n"; fi
wf_mistake() {
    local dir="$WF_W/mistake" out="$WF_W/mistake.out" pid station
    mkdir -p "$dir/run"
    { echo good; head -c 300000 /dev/zero; } > "$dir/adapter.bin"
    touch "$dir/plugged" "$dir/may"
    printf 'Home|wpa2|6|-50|a good password\n' > "$dir/points"
    (
        # Whoever runs the tests may have left files open, which a service does not get from init.
        for fd in $(ls /proc/self/fd 2> /dev/null); do [ "$fd" -gt 2 ] && eval "exec $fd>&-"; done
        exec "$WF_W/serving" "$dir"
    ) > "$out" 2>&1 &
    pid=$!
    wf_says "ready" 1 "$out"
    echo "a good password" | within 60 "$WF_W/omg-wifi" join Home --root "$dir"
    if [ -r "/proc/$pid/status" ]; then
        station=$(pgrep -P "$pid" -f -- --station)
        sed -n 's/^\(NoNewPrivs\|Seccomp\):[[:space:]]*/\1 /p' "/proc/$station/status"
        # only root may see what a program has open that nobody may look into
        case $wf_root in no) ;; *) $wf_root ls -l "/proc/$station/fd" | sed -n 's/^.* -> //p' | sed 's/:.*//' | sort | uniq -c ;; esac
    fi
    touch "$dir/puzzle"
    wf_says "ready" 2 "$out"
    wf_says '^in "Home"' 2 "$out"
    kill "$pid"
    wait "$pid" 2>/dev/null
}
wf_mistake > "$WF_W/mistake.log" 2>&1 &
wf_mistake=$!
wf_inside soon ": found" > "$WF_W/soon.log" 2>&1 &
wf_soon=$!
wf_inside late "ready" > "$WF_W/late.log" 2>&1 &
wf_late=$!
{
    wf_do
    "$WF_W/serving" "$WF_W/root" > "$WF_W/serving.out" 2>&1 &
    wf_pid=$!
    for wf_i in $(seq 100); do [ -S "$WF_W/root/run/wifi" ] && break; sleep 0.1; done
    wf_do
    echo "== an adapter that needs a file of its maker"
    touch "$WF_W/root/plugged"
    wf_until "needs a file"
    wf_do
    printf 'Home|wpa2|6|-50|a good password\nCafe|open|1|-70|\nOld|wpa3|11|-80|short\n' > "$WF_W/root/points"
    { echo good; head -c 300000 /dev/urandom; } > "$WF_W/good"
    echo "of another adapter" > "$WF_W/bad"
    echo "== somebody who does not sit at the computer"
    wf_do off
    wf_do firmware good
    touch "$WF_W/root/may"
    echo "== somebody who does, with that file"
    wf_do firmware bad
    wf_do firmware good
    wf_until "None of the networks"
    wf_do firmware good
    rm "$WF_W/root/may"
    echo "== and one who does not, now that it works"
    wf_do
    echo x | wf_do join Home
    touch "$WF_W/root/may"
    echo "== joining"
    wf_do
    echo "not the password" | wf_do join Home
    echo "a good password" | wf_do join Home
    wf_do join Hotel
    wf_do join Cafe
    wf_do join Home
    wf_do known
    wf_do
    echo "== off and on"
    wf_do off
    wf_do
    wf_do on
    wf_until "Connected with Home"
    echo "== forget"
    wf_do forget Home
    wf_do forget Hotel
    wf_until "Connected with Cafe"
    wf_do known
    wf_do leave
    wf_do | head -n 2
    echo "== unplugged and plugged in again"
    rm "$WF_W/root/plugged"
    wf_until "There is no adapter"
    wf_do join Cafe
    touch "$WF_W/root/plugged"
    wf_until "Connected with Cafe"
    echo "== the computer sleeps, twice, and who says so comes later than this service"
    for wf_i in 1 2; do
        touch "$WF_W/root/power"
        wf_says "power: {.wait" "$wf_i"
        touch "$WF_W/root/sleep"
        wf_says "power: {.ready" "$wf_i"
        wf_do | head -n 2
        rm "$WF_W/root/sleep"
        wf_until "Connected with Cafe"
        rm "$WF_W/root/power"
        sleep 0.2
    done
    echo "== the computer runs on its battery"
    touch "$WF_W/root/power"
    wf_says "power: {.wait" 3
    touch "$WF_W/root/battery"
    wf_until "to save power"
    wf_do | head -n 2
    wf_do saving sometimes
    wf_do saving never
    wf_do | head -n 2
    wf_do saving always
    rm "$WF_W/root/battery"
    sleep 0.3
    wf_do | head -n 2
    wf_do saving battery
    wf_do | head -n 2
    wf_do --wrong
    kill "$wf_pid"
    wait "$wf_pid" 2>/dev/null
} > "$WF_W/service.out" 2>&1
# How fast it sends depends on what came through until then.
assert_eq "what it says, and to whom" "" \
    "$(sed -E 's/It sends at [0-9]+ Mbit\/s( and hears at [0-9]+)?\./It sends at some Mbit\/s./' "$WF_W/service.out" | diff tests/wifi/service.expected -)"
assert_eq "its log has how much the radio hears, and why it was in no network" \
    "An adapter: cannot join \"Home\": the password is wrong
An adapter: hears 3 access points, 0 of them on 5 GHz, the best with -50 dBm" \
    "$(grep 'cannot join \"Home\"\|: hears' "$WF_W/serving.out" | sort -u)"
# How long each step took is another one every time, and a slow machine can retry a frame.
assert_eq "and what each try was like, with a number for the network and no name" \
    "network 1, channel 6, -50 dBm, wpa2 (2, for all 4, able 0), we take 2, rates 1 2 5 11: auth 0.2: 0, taken: 0, key 1, arrived, key 1, arrived, key 1, arrived, key 1, not in" \
    "$(sed -n 's/^An adapter: \(network 1,.*, not in\)$/\1/p' "$WF_W/serving.out" | sed -E -e 's/([:,]) [0-9]+ (auth|taken|key|arrived|again)/\1 \2/g' -e 's/, again//g' -e ':a' -e 's/key 1, key 1, arrived/key 1, arrived, key 1/g' -e 'ta' | head -n 1)"
assert_eq "frames get through when the computer is in a network" "true false true false true false true false true false true false true false true" \
    "$(sed -n 's/^carrier //p' "$WF_W/root/card" | xargs)"
assert_eq "and when the radio may sleep between beacons, and why" "An adapter: the radio may sleep between beacons, because the computer runs on its battery
An adapter: the radio does not sleep any more
An adapter: the radio may sleep between beacons, as somebody has said
An adapter: the radio does not sleep any more" "$(grep 'the radio' "$WF_W/serving.out")"
assert_eq "the access point hears each time that the computer goes to sleep" "2" "$(grep -c '^Cafe: .*is in, leaves$' "$WF_W/serving.out")"
wait "$wf_soon" "$wf_late"
wf_asks='{"wait": true}
{"do":"wireless","place":"0000:00:14.3"}'
assert_eq "a card in the computer does not send before it knows how strongly it may" "An adapter: found
$wf_asks
limits: {WRDS: [1, [7, 1]]}
An adapter: ready" "$(sed 's/^power: //' "$WF_W/soon.log" "$WF_W/soon.out")"
assert_eq "but not for ever, and it can hear that later" "An adapter: found
An adapter: omg-power does not say how strongly it may send in this computer
An adapter: ready
$wf_asks
limits: {WRDS: [1, [7, 1]]}" "$(sed 's/^power: //' "$WF_W/late.log" "$WF_W/late.out")"
wait "$wf_mistake"
if [ -d /proc/self/fd ]; then
    assert_eq "the part that speaks with networks has given up its rights, and has pipes open and nothing else" "Connected with Home.
NoNewPrivs 1
Seccomp 2$([ "$wf_root" = no ] || printf '\n      9 pipe')" "$(cat "$WF_W/mistake.log")"
fi
assert_eq "when it makes a mistake the log says where, and the service begins again" "An adapter: Traceback (most recent call last):
An adapter: RuntimeError: the service says something that is not known: 99
An adapter: the part that speaks with networks has ended
absent: the part that speaks with networks has ended
An adapter: found
An adapter: ready
joining \"Home\"
in \"Home\", channel 6, -50 dBm" "$(sed -n '/Traceback/,$p' "$WF_W/mistake.out" | grep -v '  File \|: network 1,')"
assert_eq "only root can read the passwords" "-rw-------" "$(ls -l "$WF_W/root/networks.json" | cut -c1-10)"
fi
