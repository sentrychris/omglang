# std/postgres with a real server, if there is one to start (Debian and Ubuntu keep it in a folder of its own).
# It listens only at a file, in the folder of the test, and is gone afterwards.

postgres_bin=""
for postgres_dir in $(dirname "$(command -v initdb 2>/dev/null || echo /nothing/x)") /usr/lib/postgresql/*/bin /opt/homebrew/opt/postgresql*/bin /usr/local/opt/postgresql*/bin; do
    if [ -x "$postgres_dir/initdb" ] && [ -x "$postgres_dir/postgres" ]; then postgres_bin="$postgres_dir"; fi
done
if [ -z "$postgres_bin" ] || [ -n "$OMG_WINDOWS" ]; then
    echo "  (std/postgres was not tried with a real server: there is none here)"
    return 0
fi

# The path of a socket has at most about 100 letters.
postgres_dir="$(mktemp -d /tmp/omg-pg-XXXXXX)"
postgres_as=""
if [ "$(id -u)" = 0 ]; then
    # It refuses to run as root.
    chown nobody "$postgres_dir"
    postgres_as="setpriv --reuid=nobody --regid=$(id -g nobody) --clear-groups --"
    if ! command -v setpriv >/dev/null 2>&1; then
        echo "  (std/postgres was not tried with a real server: it does not run as root)"
        rm -rf "$postgres_dir"
        return 0
    fi
fi
echo secret > "$postgres_dir/word"
chmod 644 "$postgres_dir/word"
if ! (cd "$postgres_dir" && $postgres_as "$postgres_bin/initdb" -D "$postgres_dir/data" -U ada --pwfile="$postgres_dir/word" --auth=scram-sha-256 -E UTF8 --locale=C -N) > "$postgres_dir/log" 2>&1; then
    fail "std/postgres: a server for the test" "$(tail -n 5 "$postgres_dir/log")"
    rm -rf "$postgres_dir"
    return 0
fi
(cd "$postgres_dir" && exec $postgres_as "$postgres_bin/postgres" -D "$postgres_dir/data" -c listen_addresses= -c "unix_socket_directories=$postgres_dir" -c fsync=off) >> "$postgres_dir/log" 2>&1 &
postgres_pid=$!
postgres_left=100
while ! grep -q "ready to accept connections" "$postgres_dir/log" && [ "$postgres_left" -gt 0 ]; do
    sleep 0.1
    postgres_left=$((postgres_left - 1))
done
# postgres_real WAY COMMAND...: the same test once for each way, one after the other, since they use the same names.
postgres_real() {
    local way="$1" said
    shift
    said="$("$@" "postgres://ada:secret@/postgres?host=$postgres_dir&connect_timeout=100" "$TMPDIR_TEST" 2>&1 < /dev/null)"
    case "$said" in
        "PASS ["*) pass "std/postgres with a real server, $way" ;;
        *) fail "std/postgres with a real server, $way" "$(printf '%s\n' "$said" | tail -n 12)" ;;
    esac
}
if [ "$postgres_left" = 0 ]; then
    fail "std/postgres: the server for the test starts" "$(tail -n 5 "$postgres_dir/log")"
else
    postgres_test="$REPO_ROOT/tests/library/postgres/real.omg"
    postgres_real run "$OMG_NATIVE" "$postgres_test"
    postgres_real vm "$OMG_NATIVE" --vm "$postgres_test"
    if [ -n "$library_cc" ] && "$OMG_NATIVE" --emit-c "$postgres_test" "$TMPDIR_TEST/postgres.c" > /dev/null 2>&1; then
        if "$library_cc" ${CFLAGS:--O1} -w "$TMPDIR_TEST/postgres.c" -I "$REPO_ROOT/bin" -o "$TMPDIR_TEST/postgres-c" $library_libs > "$TMPDIR_TEST/postgres.log" 2>&1; then
            postgres_real c "$TMPDIR_TEST/postgres-c"
        else
            fail "std/postgres with a real server, c: it builds" "$(tail -n 5 "$TMPDIR_TEST/postgres.log")"
        fi
    fi
fi
kill -INT "$postgres_pid" 2>/dev/null
wait "$postgres_pid" 2>/dev/null
rm -rf "$postgres_dir"
