# std/smtp with real connections: tests/library/smtp/send.omg sends mails to a server in Python, encrypted from the beginning and after
# STARTTLS, with passwords, and meets servers that break, are silent, or say something else than they should.

command -v python3 >/dev/null 2>&1 || { echo "  (smtp with a server skipped: python3 is not installed)"; return; }
smtp_dir="$TMPDIR_TEST/smtp"
mkdir -p "$smtp_dir"
"$OMG_NATIVE" --build tests/library/smtp/send.omg "$smtp_dir/send" > "$smtp_dir/build.log" 2>&1 || { fail "tests/library/smtp/send.omg is built" "$(cat "$smtp_dir/build.log")"; return; }
"$smtp_dir/send" cert "$smtp_dir"
python3 -I tests/library/smtp/server.py "$smtp_dir" > "$smtp_dir/server.log" 2>&1 &
smtp_server=$!
for _ in $(seq 100); do [ -f "$smtp_dir/ports" ] && break; sleep 0.1; done
within 60 "$smtp_dir/send" "$smtp_dir" 2>&1 | tr -d '\r' | sed 's/:[0-9][0-9]*: the time/: the time/; s/port [0-9][0-9]*/port N/' > "$smtp_dir/said"
touch "$smtp_dir/stop"
wait "$smtp_server"
assert_eq "std/smtp: what is sent and what goes wrong" "$(cat tests/library/smtp/said.expected)" "$(cat "$smtp_dir/said" "$smtp_dir/server.log")"
assert_eq "std/smtp: what the server got" "$(cat tests/library/smtp/mails.expected)" "$(cat "$smtp_dir/mails")"
