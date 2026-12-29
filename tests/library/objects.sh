# omg --check follows the values of a whole program. A proc that calls whatever stands in a dict makes it follow every proc whose
# name is a text somewhere, and that took minutes for programs with settings: std/json/objects.omg must not do so.

cat > "$TMPDIR_TEST/settings.omg" <<'EOF'
;;;omg
import "std/cli" as cli
import "std/config" as config
alloc p := cli.Program("a", "b", "1")
p.option("config", "the file with the settings")
alloc g := p.read()
emit config.load({a: config.value("table", {usual: {}, of: "text", secret: true}), port: config.value("int", {usual: 1})}, {file: g.config, env: "SHOP_"})
EOF
assert_eq "a program with settings is checked in time" "0" "$(within 60 "$OMG_NATIVE" --check "$TMPDIR_TEST/settings.omg" > "$TMPDIR_TEST/settings.log" 2>&1; echo $?)"
