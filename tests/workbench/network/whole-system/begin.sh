S=/tmp/os/wifi/sys; tag=$1; shift
(setsid bash $S/run.sh $tag "$@" > /dev/null 2>&1 &)
sleep 1; bash $S/wait.sh $S/$tag.log "test: login" 60 && bash $S/keys.sh a d a tab tab e n g i n e tab e n g i n e ret; bash $S/wait.sh $S/$tag.log "test: desktop" 40
