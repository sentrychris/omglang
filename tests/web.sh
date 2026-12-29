# The browser bundles: the compiler and the VM (and, for the explorer,
# the C and JS back ends) put through the JS back end by
# scripts/build-web.sh, then loaded and run the way the site's
# playground loads and runs them. The checks themselves are in
# tests/web-bundles.mjs, which says what they are.
#
# Nothing of this is checked in: the bundles are built here, into the
# test's own temp directory, by the omg under test. Needs node, like
# everything else about JavaScript; skipped without it.
#
# Before that, the pages of the site that web/pages.omg makes from docs/. It
# stops at a link that leads nowhere, so this finds those as well.

section "Web pages"

if "$OMG_NATIVE" "$REPO_ROOT/web/tests/markdown.omg" >"$TMPDIR_TEST/web-markdown.log" 2>&1; then
    pass "web/markdown.omg: $(tail -n 1 "$TMPDIR_TEST/web-markdown.log")"
else
    fail "web/markdown.omg" "$(head -n 10 "$TMPDIR_TEST/web-markdown.log")"
fi

# A site with nothing but a front page: head and foot come from there.
WEB_SITE="$TMPDIR_TEST/site"
mkdir -p "$WEB_SITE/learn"
echo '<header class="nav"><a class="nav-link" href="guide/">Learn</a></header><main></main><footer class="footer">the foot</footer>' >"$WEB_SITE/index.html"
echo '<header class="nav">old</header><main>mine</main><footer class="footer">old</footer>' >"$WEB_SITE/learn/index.html"
if (cd "$REPO_ROOT" && "$OMG_NATIVE" web/pages.omg "$WEB_SITE") >"$TMPDIR_TEST/web-pages.log" 2>&1; then
    pass "web/pages.omg makes the pages, and every link in them leads somewhere"
    if grep -q -r 'href="none' "$WEB_SITE/manual" ||
       ! grep -q '<a class="nav-link" href="../guide/" aria-current="page">Learn</a>' "$WEB_SITE/learn/index.html" ||
       ! grep -q '<main>mine</main><footer class="footer">the foot</footer>' "$WEB_SITE/learn/index.html" ||
       ! grep -q 'href="../../guide/">Learn</a>' "$WEB_SITE/manual/language/index.html" ||
       ! grep -q '<pre class="code" data-omg data-try=";;;omg' "$WEB_SITE/library/str/index.html" ||
       ! grep -q '"to":"manual/language/#' "$WEB_SITE/assets/search.json"; then
        fail "the pages have the head and foot of the front page, and the search finds them" "$(head -c 400 "$WEB_SITE/learn/index.html")"
    else
        pass "the pages have the head and foot of the front page, and the search finds them"
    fi
    (cd "$REPO_ROOT" && "$OMG_NATIVE" web/pages.omg "$WEB_SITE") >"$TMPDIR_TEST/web-pages.log" 2>&1
    if grep -q ' 0 of them changed' "$TMPDIR_TEST/web-pages.log"; then
        pass "a second time changes nothing"
    else
        fail "a second time changes nothing" "$(tail -n 5 "$TMPDIR_TEST/web-pages.log")"
    fi
else
    fail "web/pages.omg makes the pages, and every link in them leads somewhere" "$(tail -n 10 "$TMPDIR_TEST/web-pages.log")"
fi

# With two links to nowhere. Only docs/ is copied, so all links to the rest
# of the repository are reported beside them.
WEB_COPY="$TMPDIR_TEST/web-copy"
mkdir -p "$WEB_COPY"
cp -r "$REPO_ROOT/docs" "$WEB_COPY/docs"
printf '\n[a](nowhere.md) and [b](08-windows.md#no-such-part)\n' >>"$WEB_COPY/docs/07-debugging.md"
if (cd "$WEB_COPY" && "$OMG_NATIVE" "$REPO_ROOT/web/pages.omg" "$WEB_SITE") >"$TMPDIR_TEST/web-pages.log" 2>&1; then
    fail "web/pages.omg stops at links to nowhere"
elif grep -q 'nowhere.md' "$TMPDIR_TEST/web-pages.log" && grep -q '#no-such-part' "$TMPDIR_TEST/web-pages.log"; then
    pass "web/pages.omg stops at links to nowhere, and names them"
else
    fail "web/pages.omg stops at links to nowhere, and names them" "$(tail -n 5 "$TMPDIR_TEST/web-pages.log")"
fi

section "Web bundles"

if command -v node >/dev/null 2>&1; then
    WEB_OUT="$TMPDIR_TEST/web"
    if OMG_NATIVE="$OMG_NATIVE" "$REPO_ROOT/scripts/build-web.sh" "$WEB_OUT" >"$TMPDIR_TEST/web-build.log" 2>&1; then
        pass "scripts/build-web.sh builds the bundles"

        # The build must not leave this machine's paths in what it
        # writes, or two machines would publish different files: the
        # source files are named from src/browser/.
        if grep -q -F '"../compiler.omg"' "$WEB_OUT/omg-web.js" &&
           grep -q -F '"../compiler.omg"' "$WEB_OUT/omg-explorer.js" &&
           ! grep -q -F "$REPO_ROOT" "$WEB_OUT/omg-web.js" "$WEB_OUT/omg-explorer.js"; then
            pass "the bundles name their sources from their own folder"
        else
            fail "the bundles name their sources by this checkout's path" \
                "$(grep -m 3 -F 'compiler.omg"' "$WEB_OUT/omg-web.js")"
        fi

        if node "$REPO_ROOT/tests/web-bundles.mjs" "$WEB_OUT" >"$TMPDIR_TEST/web-bundles.log" 2>&1; then
            pass "tests/web-bundles.mjs: $(tail -n 1 "$TMPDIR_TEST/web-bundles.log")"
        else
            fail "tests/web-bundles.mjs"
            grep -A 4 '^\[FAIL\]' "$TMPDIR_TEST/web-bundles.log" | head -n 60
            tail -n 3 "$TMPDIR_TEST/web-bundles.log"
        fi
    else
        fail "scripts/build-web.sh builds the bundles"
        tail -n 20 "$TMPDIR_TEST/web-build.log"
    fi
else
    echo "  (skipped: node not installed)"
fi
