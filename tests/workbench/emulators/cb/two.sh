cd /tmp/w/cb; rm -rf dt/two; mkdir -p dt/two/games dt/two/home dt/two/run; ./gbt dt/two/games --games
D=/tmp/w/cb/dt/two
sed -e "s|PROGRAM|/tmp/w/cb/omg-gameboy|" -e "s|STATE|$D/state|" -e "s|GAMES|$D/games|" -e "s|SHOT|$D/shot.png|" ${1:-/home/user/omglang/tests/gameboy/two.script} > $D/two.script
env -u OMG_SCALE -u OMG_THEME -u DISPLAY OMG_FONTS=/home/user/omglang/tools/draw/fonts HOME=$D/home XDG_RUNTIME_DIR=$D/run OMG_GAMEBOY_STATE=$D/state ./omg-server --size 1500x800 --script $D/two.script 2>&1 | tail -20
ls -R $D/state $D/games $D/run | head -40
