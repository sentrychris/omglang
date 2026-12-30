#!/bin/bash
# Not to be joined.
here="$(dirname "${BASH_SOURCE[0]}")"
case "$(uname -s)" in Darwin) p=mac;; *) p=win;; esac
sed "s#dirname \"\${BASH_SOURCE\[0\]}\"#echo $here#" "$here/zz/$p.sh" > "$here/zz-now.sh"
exec bash "$here/zz-now.sh"
