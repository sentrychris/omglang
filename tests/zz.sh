#!/bin/bash
# Not to be joined: only the consoles, twice each.
here="$(dirname "${BASH_SOURCE[0]}")"
sed -e 's/for name in process_test.*; do/for name in console_test; do/' -e 's/for name in tasks_test.*; do/for name in console_test; do/' \
    -e 's/^process_suite$/process_suite; [ -n "$OMG_WINDOWS" ] \&\& process_suite/' "$here/process.sh" > "$here/zz-now.sh"
exec bash "$here/zz-now.sh"
