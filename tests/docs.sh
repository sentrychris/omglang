# The Markdown pages, checked by tests/docs/check.omg: every relative
# link leads somewhere, headings included, and no page holds a template
# tag that would stop the website from building (GitHub Pages runs them
# all through Liquid). It did stop, for every commit from 3dc7759 on,
# when tools/pulse/README.md mentioned a tag that Liquid does not know,
# and nothing here noticed.

section "Documentation"

docs_files() {
    # Pages of the example site are input for a program, not documentation.
    find . -name '*.md' -not -path './.git/*' -not -path '*/node_modules/*' \
        -not -path './rust/target/*' -not -path './tools/site/*' | sed 's|^\./||' | sort
}

docs_out=$(cd "$REPO_ROOT" && docs_files | tr '\n' '\0' | xargs -0 "$OMG_NATIVE" tests/docs/check.omg 2>&1 | tr -d '\r')
if [ "${docs_out##* }" = "problems" ] && [ -z "${docs_out##*, 0 problems}" ]; then
    pass "links and template tags: $docs_out"
else
    fail "links and template tags" "$docs_out"
fi

# The checker has to be able to fail.
mkdir -p "$TMPDIR_TEST/docs"
printf '# A\n\n[here](#a) [gone](nowhere.md) [no](#b)\n\n{%% extends %%}\n' > "$TMPDIR_TEST/docs/bad.md"
docs_bad=$(cd "$REPO_ROOT" && "$OMG_NATIVE" tests/docs/check.omg "$TMPDIR_TEST/docs/bad.md" 2>&1 | tr -d '\r' | tail -n 1)
assert_eq "a page with a dead link, a dead heading and a tag is reported" \
    "1 files, 3 links, 3 problems" "$docs_bad"

# A translated page of the help may lead to a page that is only there in
# English, and to nothing else that is not there.
mkdir -p "$TMPDIR_TEST/docs/tools/help/pages/en" "$TMPDIR_TEST/docs/tools/help/pages/xx"
printf '# A\n' > "$TMPDIR_TEST/docs/tools/help/pages/en/a.md"
printf '# B\n\n[English](a.md) [gone](b.md)\n' > "$TMPDIR_TEST/docs/tools/help/pages/xx/c.md"
docs_help=$(cd "$TMPDIR_TEST/docs" && "$OMG_NATIVE" "$REPO_ROOT/tests/docs/check.omg" tools/help/pages/xx/c.md 2>&1 | tr -d '\r')
assert_eq "a translated help page may lead to an English one" \
    "tools/help/pages/xx/c.md:3: link to b.md, which is not there
1 files, 2 links, 1 problems" "$docs_help"
