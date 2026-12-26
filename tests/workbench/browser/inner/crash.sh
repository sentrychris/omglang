# crash.sh SEED: 6 series of 600 pages each, laid out one after another, in both modes
cd /tmp/w/inn
for m in plain styles tables; do for q in q n; do (
python3 gen.py $1 600 $m | sed "s/d.innerHTML=h;/d.innerHTML=h;if(i%3==0)d.style.cssText=['display:flex','display:grid','width:50px','columns:2','position:absolute'][i%5];else d.style.cssText='';console.log('H',i,d.offsetHeight);/" > c$m$q$1.html
[ $q = q ] && sed -i 's/<!doctype html>//' c$m$q$1.html
timeout 50 /tmp/w/svg/browser --dump --console --wait 20000 c$m$q$1.html > c$m$q$1.b 2>&1; n=$(grep -c "^H" c$m$q$1.b); [ $n = 600 ] && rm c$m$q$1.* || echo "$m $q $1: $n $(grep -o 'could not show[^<]*' c$m$q$1.b | cut -c1-120)" ) & done; wait; done
