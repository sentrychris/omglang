# desk.sh SCRIPT: a script with the browser that was built last, without a server
t=/tmp/w/geo/desk.d; rm -rf $t; mkdir -p $t/home/notes $t/home/Documents $t/run; printf 1st! > $t/home/notes/one.txt; printf 2nd > $t/home/notes/two.csv; echo "<p>" > $t/home/notes/three.html; cd /tmp/w/psl
sed -e "s|START http://one.test/page/|/tmp/w/svg/browser $PWD/tests/browser/pages/js/|" $1 > $t/script
env -u XDG_DATA_HOME HOME=$t/home XDG_CONFIG_HOME=/nowhere XDG_DATA_DIRS=/nowhere XDG_RUNTIME_DIR=$t/run OMG_FONTS=$PWD/tools/draw/fonts /tmp/w/memo/desk --size 1100x760 --script $t/script 2>&1 | grep -v '^DISPLAY='
