# Files that the browser saves, and windows that it opens. Part of
# tests/browser.sh: the browser is built, and the server plays every site at
# $BR_PORT. A second one sends files slowly, or not to the end (pour.omg).

BR_POUR=127.0.0.1:19990
br_built pour
"$BR_W/pour" "${BR_POUR#*:}" &
br_pours=$!

assert_eq "files are called what Chromium calls them, or something safer" "245 names, 0 wrong" "$(br files tests/browser/files.txt)"

br_folder() { env -u USERPROFILE -u SystemRoot HOME="$1" XDG_CONFIG_HOME="$BR_W/dirs" "$BR_W/check" folder usual; }
if [ -z "$OMG_WINDOWS" ]; then
    mkdir "$BR_W/dirs"
    br_seen=$(br_folder /home/ada)
    for br_c in '$HOME/Geladenes' '/data/../in' '$HOME/' 'not/a/path'; do
        printf '# made by the desktop\nXDG_DESKTOP_DIR="$HOME/Schreibtisch"\nXDG_DOWNLOAD_DIR="%s"\n' "$br_c" > "$BR_W/dirs/user-dirs.dirs"
        br_seen="$br_seen $(br_folder /home/ada)"
    done
    assert_eq "they go where the user's desktop has them" "/home/ada/Downloads /home/ada/Geladenes /in /home/ada/Downloads /home/ada/Downloads" "$br_seen"
fi

# `br_save FOLDER OPTIONS... ADDRESS`: go there; what is saved goes to that
# folder, and what the browser says about it comes out.
br_save() {
    local folder="$1"
    shift
    "$BR_W/browser" --dump --wait 300 --downloads "$BR_W/$folder" "$@" 2>&1 | tr -d '\r' | sed -n 's/^browser: //p'
}
br_poured() { printf 'http://%s/pour?n=%s&how=%s&h=%s&h=%s' $BR_POUR "$1" "$2" "$(br_quoted "Content-Type: application/x-foo")" "$(br_quoted "Content-Disposition: attachment; filename=$2")"; }
for br_c in length chunks close cut; do
    br_save poured "$(br_poured 1000001 $br_c)&ms=200" >> "$BR_W/said.txt" &
    eval "br_$br_c=$!"
done
wait $br_length $br_chunks $br_close $br_cut
curl -s -m 20 -o "$BR_W/want" "$(br_poured 1000001 length)"
assert_eq "a large file is saved, however its server sends it" "same same same" \
    "$(for br_c in length chunks close; do cmp -s "$BR_W/poured/$br_c" "$BR_W/want" && echo same; done | tr '\n' ' ' | sed 's/ $//')"
assert_eq "one that ends too early is not, and leaves nothing" "cut is not saved: the connection was lost
chunks
close
length" "$(cat "$BR_W/said.txt"; ls "$BR_W/poured")"

br_save lost "$(br_poured 1000000 length)&ms=1500" > "$BR_W/said.txt" &
br_job=$!
for br_c in $(seq 40); do
    rm "$BR_W/lost"/*.part 2>/dev/null && break
    sleep 0.05
done
wait $br_job
assert_eq "when somebody removes it on the way there is nothing in the end" "length is not saved " "$(sed 's/:.*//' "$BR_W/said.txt") $(ls "$BR_W/lost")"

br_save packed "$BR_AT/gzip?text/plain"
br_save packed "$BR_AT/gzip?application/gzip"
br_save packed "$BR_AT/gzip?text/plain"
assert_eq "what was packed for the way is unpacked, what is a packed file is not, and nothing is written over" \
    "packed: squeezed, then sent
packed (2): 1f8b
packed (3): squeezed, then sent" "$(cd "$BR_W/packed" && for br_c in *; do
        if [ "$(head -c 2 "$br_c" | od -An -tx1 | tr -d ' \n')" = 1f8b ]; then echo "$br_c: 1f8b"; else echo "$br_c: $(cat "$br_c")"; fi
    done)"

echo "in the way" > "$BR_W/occupied"
assert_contains "where nothing can be written the user hears why" "packed is not saved: " "$(br_save occupied "$BR_AT/gzip?text/plain")"

# A page of one.test that wants the user to have three files.
br_wants='const go = n => { location.href = "/say/1?h=" + encodeURIComponent("Content-Disposition: attachment; filename=" + n) + "&b=" + n }
let n = 0; setInterval(() => { if (n < 3) go("n" + ++n) }, 60)'
br_save wanted --wait 1000 --proxy 127.0.0.1:$BR_PORT "$(br_site one.test "" "$br_wants")"
assert_eq "a page has one file for the user, and not another without being asked" "n1" "$(ls "$BR_W/wanted")"
br_save sandbox --proxy 127.0.0.1:$BR_PORT "$(br_site one.test $'\nContent-Security-Policy: sandbox allow-scripts' "$br_wants")"
assert_eq "... and none when its own rules say so" "" "$(ls "$BR_W/sandbox" 2>/dev/null)"
mkdir "$BR_W/nobody"
HOME="$BR_W/nobody" USERPROFILE="$BR_W/nobody" "$BR_W/browser" --dump --wait 300 --proxy 127.0.0.1:$BR_PORT "$(br_site one.test "" "$br_wants")" >/dev/null 2>&1
assert_eq "without a window nothing is saved, unless there is a folder for it" "" "$(ls -A "$BR_W/nobody")"

# the list of them
br_kept() { "$BR_W/browser" --dump --wait 200 --profile "$BR_W/files" --downloads "$BR_W/listed" "$@" 2>&1 | tr -d '\r'; }
br_kept "$BR_AT/gzip?text/plain" >/dev/null
br_kept --private "$BR_AT/gzip?application/gzip" >/dev/null
mv "$BR_W/listed/packed (2)" "$BR_W/private"
br_kept "$BR_AT/gzip?application/zip" >/dev/null
mv "$BR_W/listed/packed (2)" "$BR_W/moved"
br_rows() {
    br_kept about:downloads | sed 's/<h2>/\
/g' | sed -n 's/<[^>]*>/ /g; s/ http.*//; s/   */ /g; s/ $//; 2,$p'
}
assert_eq "the list has what was saved, but not from a private window" "packed (2) It is not there any more Remove from this list
packed 19 bytes Show folder Remove from this list" "$(br_rows)"
br_c=$(br_kept about:downloads | grep -o 'about:download-remove?[0-9a-f-]*' | tail -n 1)
br_kept "$br_c" >/dev/null
assert_eq "... an entry can be removed" "packed (2) It is not there any more Remove from this list" "$(br_rows)"
br_kept about:forget-everything >/dev/null
assert_eq "... and all of them, while the files stay" "None yet. 1" "$(br_kept about:downloads | grep -o 'None yet\.') $(ls "$BR_W/listed" | wc -l | tr -d ' ')"

for br_c in 1 2 3 4 5 6 7 8; do
    br_save together "$BR_AT/gzip?text/plain" &
    eval "br_job$br_c=$!"
done
wait $br_job1 $br_job2 $br_job3 $br_job4 $br_job5 $br_job6 $br_job7 $br_job8
assert_eq "windows that save a file of the same name at the same time have one each" "8 0" "$(ls "$BR_W/together" | wc -l | tr -d ' ') $(find "$BR_W/together" -type l | wc -l | tr -d ' ')"
printf 'a log\0with an odd byte\n' > "$BR_W/odd.txt"
assert_contains "a file on the disk is shown, whatever is in it" "with an odd byte" "$(br_kept "$BR_W/odd.txt")"
assert_contains "... so is a table, when no file can be saved" "1;2" "$("$BR_W/browser" --dump "$BR_AT/say/1?h=Content-Type:%20text/csv&b=1;2")"
assert_contains "... and so is a feed" "&lt;feed" "$(br_kept "$BR_AT/say/1?h=Content-Type:%20application/atom%2Bxml&b=%3Cfeed%3E")"
br_kept --downloads "$BR_W/occupied" about:download-folder >/dev/null
assert_eq "a folder that cannot be made is no reason to end" "0" "$?"
br_kept "$(printf '%s/say/1?h=%s&b=x' "$BR_AT" "$(br_quoted "Content-Type: image/jpg")")" >/dev/null
assert_eq "a picture is shown, also when its server has the wrong word for it" "packed" "$(cd "$BR_W/listed" && echo *)"
"$BR_W/browser" --dump --wait 2000 --profile "$BR_W/failing" --downloads "$BR_W/failed" "$BR_AT/page/trouble.html?failing" >/dev/null 2>&1
assert_eq "a page cannot fill the list with what fails" "1" "$("$BR_W/browser" --dump --profile "$BR_W/failing" about:downloads | grep -o '<h2>' | wc -l | tr -d ' ')"
assert_eq "a page is saved under its title" "Welcome to example.com.html AC-DC.html Version 2.0.html" "$(br titled "Welcome to example.com" " AC/DC" "Version 2.0 " | tr '\n' ' ' | sed 's/ $//')"
br older "$BR_W/older"
assert_contains "what another version has left is no reason to end" "None yet" "$("$BR_W/browser" --dump --profile "$BR_W/older" about:downloads 2>&1)"

# --- a user at a window ---

if [ "$(omg_default_target)" = linux-x64 ]; then
    # `br_at_window SCRIPT BROWSER`: a user without any files yet
    br_at_window() {
        local place="$BR_W/user-$1"
        mkdir -p "$place/home" "$place/run"
        sed -e "s|START|$BR_W/$2|" -e "s|DOWN|$place/home/Downloads|g" -e "s|SITE|localhost:$BR_PORT|g" -e "s|POUR|$BR_POUR|" -e "s|MAILED|$BR_W/mailed|" "tests/browser/$1.script" > "$place/script"
        env -u XDG_DATA_HOME HOME="$place/home" XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR="$place/run" \
            OMG_FONTS="$REPO_ROOT/tools/draw/fonts" "$BR_W/desk" --size 1100x760 --script "$place/script" 2>&1 | grep -v '^DISPLAY='
    }
    assert_eq "a login lives on in a window that has only just been asked for" '["login=1","",0]' "$(br handed "$BR_W/handed")"
    curl -s -m 5 "$BR_AT/heard" >/dev/null 2>&1
    assert_eq "windows open for links, forms, scripts and keys" "a link that wants a window has one, with the logins that end with the browser
so does any link with Ctrl or the middle button
a page gets one for a click, which can close itself
but not the one of the user
own [login=1; told=1] one.test 3 still here: 1098x731 at 0,0 front
a private window opens private ones
own [login=1; told=1] one.test 3 still here: 1098x731 at 0,0 front" "$(br_at_window windows start)"
    assert_eq "... which know that a page has asked for them, and not the user" "blank Referer=http://one.test/page/windows.html Cookie=login=1
plain Referer=http://one.test/ Cookie=lax=1
plain Referer=http://one.test/ Cookie=lax=1
silent Cookie=lax=1
form Origin=http://one.test Referer=http://one.test/ Content-Type=application/x-www-form-urlencoded <a=1>
typed Cookie=strict=1; lax=1" "$(curl -s -m 5 "$BR_AT/heard" | sed -n 's/^[A-Z]* [a-z.]*\/say\/\(blank\|plain\|silent\|form\|typed\)/\1/p' | awk '!($1 == "blank" && seen++)')"
    assert_eq "menus with several lines and sliders do what the mouse says, and tell the page" "a line of a menu that shows several
not one that is switched off, and nothing changes when it is the same
the last, and nothing below it
a slider goes to the mouse
and stays with it until the button is let go
in the steps that the page wants" "$(br_at_window controls start)"
    assert_eq "... also with groups, several choices, Ctrl, Shift and the wheel" "the name of a group cannot be chosen
nor can an option that is off
the wheel moves the lines and not the page
Ctrl adds a line or takes one away
Shift takes all from the line that was chosen last
a mouse that is let go elsewhere has not clicked
a list begins with what is chosen in sight
what stays where it is does so behind glass" "$(br_at_window choosing start)"
    mkdir -p "$BR_W/user-sending/home/notes" "$BR_W/user-sending/home/Documents"
    printf '1st!' > "$BR_W/user-sending/home/notes/one.txt"
    printf '2nd' > "$BR_W/user-sending/home/notes/two.csv"
    printf '<p>' > "$BR_W/user-sending/home/notes/three.html"
    assert_eq "a user fills in a form and hears what is wrong with it" "not sent while a field is empty that must not be, and the user is told why
F29900
FFFFFF
... in the field that wants it
no more letters than may be, and none where nobody may write
a label ticks its box, and one radio button puts out the other
Enter presses the button
a picture says where it was pressed
everything as it was
files are chosen from the folders of the user
... with keys or the mouse, and only the kinds that the page wants" "$(br_at_window sending start)"
    assert_eq "the mouse over a page: :hover, :active, :focus, and what scripts hear of it, as in Chromium" "a menu opens under the mouse and closes when it leaves
a button that is pressed
a field that has the keyboard, and what is beside it
... and is right once something stands in it
a page that does not want what the mouse does otherwise
AAAA00
a slider that keeps the mouse
a button that is off, and the other buttons of the mouse" "$(br_at_window pointing start)"
    assert_eq "popovers and dialogs go away with a click beside them and with Escape, as in Chromium" "a button opens a menu, out of what would cut it off and above all others
a click in it changes nothing, one beside it closes it
one that closes only when a script or a button says so
Escape closes the other
the button that opened it closes it
a dialog with all of the page behind glass
... and a click there closes it" "$(br_at_window popping start)"
    assert_eq "boxes that scroll go with the wheel, keys and their bars, as the page hears" "the box inside first, then the one around it, then the page
a box that keeps it to itself
a page may keep the wheel for itself
with Shift it goes across
not a box that hides what is too long
keys go to what was clicked last, and out from there
the thumb of a bar goes with the mouse, and beside it a click goes on by a page
two fingers on a touchpad go across too" "$(br_at_window rolling start)"
    assert_eq "back and forward between entries that a page has made" "twice at once
an entry that gets another address when one comes there, and the others keep theirs
loading the page again while it is busy with going back
http://one.test/page/stepping.html?second" "$(br_at_window stepping start)"
    assert_eq "a magnifier goes along with the keyboard, from link to link" "2.0 times, 550x380 at 4,149
2.0 times, 550x380 at 0,0
2.0 times, 550x380 at 485,320" "$(br_at_window magnified start)"
    assert_eq "scripts that take long or for ever: nothing is lost, and Escape ends them" "what the user does while a script runs is not lost
the user is told that one does not end
Escape ends it, and with it all scripts of the page
the next page runs
one that never ends while its page loads
a window can be closed while one runs" "$(br_at_window stuck start)"
    printf '#!/bin/sh\nexec "%s/browser" "$@"\n' "$BR_W" > "$BR_W/direct"
    chmod +x "$BR_W/direct"
    assert_eq "files are saved while the page goes on" "a page may save one file, and goes on where it was
others come while a large one is on its way
a window that was opened for a file shows the list
the large one is here
the window asks before it gives one up" "$(br_at_window saving direct)"
    assert_eq "... and nothing else is left" "data.txt first.txt many1.txt named.txt slow.bin table.csv window.txt" \
        "$(ls "$BR_W/user-saving/home/Downloads" | tr '\n' ' ' | sed 's/ $//')"
    assert_eq "what can go wrong while files come" "a server that sends nothing
an address with nothing in it
the user goes elsewhere before the server has answered
an address is typed while the list changes
... and while a page comes
a file is stopped in the list
a window closes itself when its file is here
the end of a page can be reached
what the user does with the strip is no leave for the page
nor is it held against the next page what that one wanted
a click is good for one file and one window
half an address
a window that was to close stays to say what went wrong
http://localhost:$BR_PORT/say/1?ms=1200
a page that is shut in saves nothing, and says so
... nor does a window that it opens
... in which no script runs either
... unless its site has said so
a page that waited for its style has it after a file
... and when the user stops what it leads to
what came back for a form is saved as it is
going back to a file changes nothing
a page that is stopped before its scripts have run is there to its end
http://localhost:$BR_PORT/page/leading.html
... is what stands above a page that leads somewhere else
Popping: 1098x731 at 0,0 front
the keys of the browser are no leave for the page" "$(br_at_window trouble direct)"
    assert_eq "... which has asked for each only once" "POST localhost:$BR_PORT/say/form Origin=http://localhost:$BR_PORT Referer=http://localhost:$BR_PORT/page/trouble.html Content-Type=application/x-www-form-urlencoded <a=1>" "$(curl -s -m 5 "$BR_AT/heard" | grep '^[A-Z]* [^ ]*/say/\(form\|gone\)')"
    assert_eq "... and only what was asked for is there" "auto.txt back.txt both.txt child.bin form.html invoice.txt junk1.txt late.txt later.txt styled.txt" \
        "$(ls "$BR_W/user-trouble/home/Downloads" | tr '\n' ' ' | sed 's/ $//')"
    curl -s -m 5 "$BR_AT/heard" >/dev/null 2>&1
    assert_eq "a server that asks for a name and a password: a window for them" "a name and a password that are not right are asked for again
with the right ones there is the page
a window that the page opens knows them
a private one does not
whoever does not say gets what the server has for that
and one can go somewhere else instead
the mouse does as well" "$(br_at_window login direct)"
    assert_eq "... which is laid out in the mirror for those who write so" "the button that sends it is on the left
... and beside it the one for whoever does not say" "$(OMG_LANGUAGE=ar br_at_window asking direct)"
    assert_eq "... which goes nowhere but to that server, where it asks" "1
2
2 anna:annaworl
2 anna:annaword
3 anna:annaword
4
5 anna:annaword
6 anna:annaword
7 anna:annaword
7 Digest
8
8 việt:word" "$( (curl -s -m 5 "$BR_AT/heard"; echo) | sed -n 's/^[A-Z]* [a-z0-9:]*\/say\/in\/\([0-9]\)/\1/p' | sed 's/Referer=[^ ]* *//; s/Authorization=//; s/Digest .*/Digest/' | while read -r n way word; do echo "$n${way:+ }$([ "$way" = Basic ] && echo "$word" | openssl base64 -d || echo "$way")"; done)"
    br_programs="$BR_W/user-opening/home/.local/share/applications"
    mkdir -p "$br_programs"
    printf '#!/bin/sh\necho "$1." >> "%s/user-opening/home/shown"\n' "$BR_W" > "$BR_W/viewer"
    chmod +x "$BR_W/viewer"
    printf '[Desktop Entry]\nType=Application\nName=Viewer\nExec=%s %%f\nMimeType=application/pdf;inode/directory;\n' "$BR_W/viewer" > "$br_programs/viewer.desktop"
    assert_eq "a saved file is opened by the program that the desktop has for it" "the file is opened
so is its folder
a message stays" "$(br_at_window opening direct)"
fi
kill $br_pours
wait $br_pours 2>/dev/null
