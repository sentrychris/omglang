# std/config with the real environment, and a program that shows what is wrong and ends.

cat > "$TMPDIR_TEST/config.omg" <<'EOF'
;;;omg
import "std/config" as config
alloc shape := {port: 80, name: config.value("text")}
try {
    alloc settings := config.load(shape, {env: "OMG_TRY_"})
    emit f"{settings.port} {settings.name}"
} except err: ConfigError { exit_with_error(err) }
EOF
library_config() {
    local way="$1"
    shift
    assert_eq "std/config, $way: the environment" "81 ä b" "$(OMG_TRY_PORT=81 OMG_TRY_NAME='ä b' "$@" 2>&1 | tr -d '\r')"
    assert_eq "std/config, $way: a setting that is missing" "ConfigError: name: is missing. It can stand in OMG_TRY_NAME" "$("$@" 2>&1 | tr -d '\r' | grep ConfigError)"
}
library_config run "$OMG_NATIVE" "$TMPDIR_TEST/config.omg"
if command -v node >/dev/null 2>&1; then
    "$OMG_NATIVE" --emit-js "$TMPDIR_TEST/config.omg" "$TMPDIR_TEST/config.js"
    library_config js node "$TMPDIR_TEST/config.js"
fi
