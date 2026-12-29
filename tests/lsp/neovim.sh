#!/bin/bash
# The language server in a real Neovim, with the configuration that
# tools/lsp/README.md shows. Not one of the suites: it needs `nvim` (0.8 to 0.11).
#
#     tests/lsp/neovim.sh [omg-lsp]
#
# Without a server it builds one. OMG names another omg than bin/omg.

set -eu
cd "$(dirname "${BASH_SOURCE[0]}")/../.."
command -v nvim >/dev/null || { echo "There is no nvim here." >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/bin" "$work/project/.git" "$work/home"
if [ $# -gt 0 ]; then
    cp "$1" "$work/bin/omg-lsp"
else
    "${OMG:-bin/omg}" --build tools/lsp/lsp.omg "$work/bin/omg-lsp" >/dev/null
fi
ln -s "$(realpath bin/std)" "$work/bin/std"
# The first piece of Lua in the README is the one for Neovim.
awk '/^```lua$/ { on = 1; next } /^```$/ { if (on) exit } on' tools/lsp/README.md > "$work/init.lua"
grep -q omg-lsp "$work/init.lua"
cat > "$work/project/shop.omg" <<'OMG'
;;;omg
import "stock.omg" as stock
proc total(basket) {
    alloc sum := stock.price_of("pear")
    return sum + length(basket)
}
alloc basket := {apple: 3, pear: 2}
emit total(basket, 1)
OMG
cat > "$work/project/stock.omg" <<'OMG'
;;;omg
alloc PRICES := {apple: 5, pear: 7}

# The price of one.
proc price_of(name) { return PRICES[name] }
OMG
script="$PWD/tests/lsp/neovim.lua"
nvim --version | head -n 1
cd "$work/project"
HOME="$work/home" XDG_STATE_HOME="$work/home" PATH="$work/bin:$PATH" timeout 60 nvim --headless -n -i NONE -u "$work/init.lua" -c "luafile $script"
