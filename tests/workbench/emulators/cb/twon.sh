# twon.sh N SCRIPT
cd /tmp/w/cb; D=/tmp/w/cb/dt/two$1; rm -rf $D; mkdir -p $D/games $D/home $D/run; ./gbt $D/games --games
sed -e "s|PROGRAM|/tmp/w/cb/omg-gameboy|" -e "s|STATE|$D/state|" -e "s|GAMES|$D/games|" -e "s|SHOT|$D/shot.png|" $2 > $D/two.script
timeout 100 env -u OMG_SCALE -u OMG_THEME -u DISPLAY OMG_FONTS=/home/user/omglang/tools/draw/fonts HOME=$D/home XDG_RUNTIME_DIR=$D/run OMG_GAMEBOY_STATE=$D/state ./omg-server --size 1500x800 --script $D/two.script 2>&1 | tail -n +2 | sed "s/^/$1: /"
