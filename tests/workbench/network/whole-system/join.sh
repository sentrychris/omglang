# from the desktop: opens the list, joins Home
S=/tmp/os/wifi/sys
bash $S/mouse.sh 1400 900; bash $S/mouse.sh -84 -22 click; sleep 2.5
bash $S/mouse.sh -180 -${UP:-266} click; sleep 0.7; bash $S/keys.sh a spc g o o d spc p a s s w o r d ret
bash $S/wait.sh $S/$1.log "NET. address 192" 20
