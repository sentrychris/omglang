s=open('/tmp/os/fclean/tests/folders/mounted.sh').read()
a=s.index('# --- in memory'); b=s.index('# --- the command, over SSH'); c=s.index('# between NAME PORT'); d=s.index('mkdir -p "$D/ft-cut"'); e=s.index('# --- a server that says nothing any more'); f=s.index('# --- computers that have'); 
setup=s[b:s.index('mkdir -p "$D/ft-ssh/inside"')]
big='head -c 20000000 /dev/urandom > "$D/large"\n'
open('mounted1.sh','w').write(s[:b])
open('mounted2.sh','w').write(s[:a]+big+s[b:c])
open('mounted3.sh','w').write(s[:a]+setup+s[c:e])
open('mounted4.sh','w').write(s[:a]+setup+s[c:d]+s[e:f])
samba='''
printf '#!/bin/sh\\necho "%s"\\n' 'a $trange password' | sed 's/\\$/\\\\$/' > "$D/right.sh"
printf '#!/bin/sh\\necho x >> %s/asked\\necho wrong\\n' "$D" > "$D/wrong.sh"
chmod +x "$D/right.sh" "$D/wrong.sh"
export SSH_ASKPASS="$D/right.sh" SSH_ASKPASS_REQUIRE=force HOME="$D/home" USER=root
mkdir -p "$HOME"; F="$BIN/omg-folder"; KINDS=yes
head -c 20000000 /dev/urandom > "$D/large"
A="smb://omgtest@10.0.2.2:4455/share/ft-os"
is "a shared folder" "/net/10.0.2.2-ft-os" "$("$F" open "$A" 2>&1)"
M=/net/10.0.2.2-ft-os
rm -rf "$M"/*
same "500 random calls on it" $M 106 500 x
cp "$D/large" $M/large
is "20 MB there and back" "$(md5sum < "$D/large")" "$(md5sum < $M/large)"
rm $M/large
( mkdir $M/names && cd $M/names || exit
  echo text > a; cp a A 2> /dev/null
  is "two spellings of a name are one file" "text yes" "$(cat a) $([ a -ef A ] && echo yes)"
  is "a new spelling" "A" "$("$BIN/mv" a A 2>&1; ls)" )
is "it is closed" "0" "$("$F" close "$A" > /dev/null 2>&1; echo $?)"
is "a wrong password is asked for three times, and that is all" "1 3" "$(SSH_ASKPASS="$D/wrong.sh" "$F" open "$A" > "$D/out" 2>&1; echo "$? $(wc -l < "$D/asked")")"
is "a folder that is not shared" "1 10.0.2.2 has no folder ft-other" "$("$F" open "smb://omgtest@10.0.2.2:4455/ft-other" > "$D/out" 2>&1; echo "$? $(grep -o "10.0.2.2 has no.*" "$D/out")")"
"$F" shares "smb://omgtest@10.0.2.2:4455"
for port in 4461 4462 4463 4464 4465 4466; do
    M=$("$F" open "smb://omgtest@10.0.2.2:$port/share/ft-os" 2> "$D/out") || cat "$D/out"
    same "60 random calls, port $port" "$M" 108 60 x
    "$F" close "$M"
done
'''
open('mounted5.sh','w').write(s[:a]+samba)
