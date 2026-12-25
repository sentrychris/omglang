#!/bin/bash
# The notes of a release: scripts/release-notes.omg takes them out of the
# changelog. The rest of a release takes a while to build, and is tried
# by .github/workflows/release.yml whenever something it is made with
# changes.

set -u
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
require_native_toolchain

cd "$REPO_ROOT"

section "Release notes"

cat > "$TMPDIR_TEST/changes.md" <<'EOF_CHANGES'
# Changelog

Words at the top.

## Unreleased

## 1.10.0 (2027-01-02)

A paragraph over
two lines.

### Added

- A thing, see [the page](docs/page.md) and
  [the web](https://example.org/a).
- Another ([#12](#12)).
  1. first
  2. second

```sh
one
two
```

| a | b |
| - | - |
| 1 | 2 |

## 1.1.0

- Older.
EOF_CHANGES

notes() {
    "$OMG_NATIVE" scripts/release-notes.omg "$TMPDIR_TEST/changes.md" "$@" 2>&1 | tr -d '\r'
}

assert_eq "one version's part, lines joined, links to files made whole" \
'A paragraph over two lines.

### Added

- A thing, see [the page](https://x.test/v1/docs/page.md) and [the web](https://example.org/a).
- Another ([#12](#12)).
  1. first
  2. second

```sh
one
two
```

| a | b |
| - | - |
| 1 | 2 |' "$(notes 1.10.0 https://x.test/v1/)"
assert_eq "the last version in the file" "- Older." "$(notes 1.1.0)"
assert_contains "1.1 is not 1.1.0" 'no heading "## 1.1"' "$(notes 1.1)"
assert_contains "a heading with nothing under it is an error" 'nothing under "## Unreleased"' "$(notes Unreleased)"

version=$("$OMG_NATIVE" --version | tr -d '\r')
assert_eq "omg --version is the version that a release is named after" \
    "omg-native-build: v$(sed -n 's/^alloc VERSION := "\(.*\)"$/\1/p' src/omg.omg | tr -d '\r')" "$version"
