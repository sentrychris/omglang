# one.sh SEED FRAMES GAME : keeps all pictures in /dev/shm/k/GAME.a and .b (delete afterwards)
mkdir -p /dev/shm/k; cd /tmp/w/ga; g=/tmp/roms/hbgba/$3.gba; ./ref "$g" $2 1 $1 /dev/shm/k/$3.b; ./all "$g" $2 1 $1 /dev/shm/k/$3.a >/dev/null
