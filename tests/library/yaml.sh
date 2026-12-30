# std/yaml beside PyYAML, in both directions: it reads what PyYAML wrote in many styles, and PyYAML reads what it wrote.

yaml_data="$REPO_ROOT/tests/library/yaml"
if ! python3 -c "import yaml" 2>/dev/null; then
    echo "  (yaml beside PyYAML skipped: python3 has no module yaml)"
    return
fi
python3 "$yaml_data/values.py" make 1 3000 "$TMPDIR_TEST/values.json"
assert_eq "std/yaml reads what PyYAML writes" "3000 written, 0 read back wrong" \
    "$("$OMG_NATIVE" "$yaml_data/written.omg" "$TMPDIR_TEST/values.json" "$TMPDIR_TEST/written.json" 2>&1 | tr -d '\r')"
assert_eq "PyYAML reads what std/yaml writes" "3000 read, 0 other" \
    "$(python3 "$yaml_data/values.py" check "$TMPDIR_TEST/values.json" "$TMPDIR_TEST/written.json" 2>&1 | tr -d '\r')"
