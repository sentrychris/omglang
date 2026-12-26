# show.sh N [WIDTH]: the N shortest that differ
head -${1:-4} r.txt | while read i k n; do grep "console.log($k,out" p$i.js | sed "s/^await (async()=>{n=steps=x=0;out=\[\];try{//; s/}catch(e){l('X',typeof.*//" | cut -c1-${2:-900}; grep "^$k " a$i.txt | cut -c1-500; grep "^$k " b$i.txt | cut -c1-500; done
