# std/mail beside the package email of Python: mails that Python made up are read, and Python reads mails that std/mail has written.

command -v python3 >/dev/null 2>&1 || { echo "  (mail beside Python skipped: python3 is not installed)"; return; }
"$OMG_NATIVE" --build tests/library/mail/post.omg "$TMPDIR_TEST/post" > "$TMPDIR_TEST/post.log" 2>&1 || { fail "tests/library/mail/post.omg is built" "$(cat "$TMPDIR_TEST/post.log")"; return; }
assert_eq "std/mail reads what Python wrote" "1000 mails, 0 differences" "$(python3 -I tests/library/mail/read.py "$TMPDIR_TEST/post" 1000 2>&1 | tr -d '\r')"
assert_eq "Python reads what std/mail wrote" "1000 mails, 0 not as they should be" "$(python3 -I tests/library/mail/written.py "$TMPDIR_TEST/post" 1000 2>&1 | tr -d '\r')"
