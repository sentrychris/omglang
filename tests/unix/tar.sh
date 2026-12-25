# tar
umask 022
mkdir -p t/sub/deep t/empty; printf 'one\n' > t/a; seq 1 9999 > t/sub/numbers; : > t/zero; head -c 512 /dev/zero > t/block; echo x > "t/two words"; printf 'x' > t/sub/deep/é
chmod 600 t/a; chmod 755 t/zero; chmod 700 t/sub/deep; ln -s a t/link; ln -s ../t/sub t/dirlink; ln -s /nowhere/at/all t/dead
times() { find t -type f -exec touch -d 2024-05-06T07:08:09Z {} +; touch -d 2024-05-06T07:08:09Z t/sub/deep t/sub t/empty t; }
times
long=t/$(printf 'd%.0s' {1..60})/$(printf 'e%.0s' {1..60})/$(printf 'f%.0s' {1..60}); mkdir -p "$long"; echo long > "$long/$(printf 'g%.0s' {1..120})"; times
list() { sed 's/^\([^ ]*\) [^ ]* *\([0-9]*\) [0-9-]* [0-9:]* /\1 \2 /'; }
echo "-- make and list"
tar -cf a.tar --owner=ada:1000 --group=people:1000 --sort=name t; echo "$?"
tar -tf a.tar; tar -tvf a.tar t/a t/sub t/empty t/zero t/block; echo "$?"; tar -tvf a.tar t/link t/dead t/dirlink | list
tar tvf a.tar | list | tail -n 5
echo "-- unpack"
mkdir out; tar -xf a.tar -C out; echo "$?"; (cd out && find t | sort | while read -r f; do [ -h "$f" ] && echo "$f -> $(readlink "$f")" || stat -c '%n %a %Y' "$f" | sed 's/\(d\{60\}\|ggg\).*/\1/'; done); diff -r t out/t && echo same
echo "-- some of it"
mkdir some; tar -xvf a.tar -C some t/sub/deep t/a; echo "$?"; find some | sort
tar -xOf a.tar t/a t/sub/numbers | tail -n 2
tar -tf a.tar t/nothing; echo "$?"; tar -xf a.tar -C nodir; echo "$?"
tar -tf a.tar --wildcards 't/*o*' ; tar -tf a.tar --exclude=sub --exclude='d*' --exclude 't/z*'
mkdir cut; tar -xf a.tar -C cut --strip-components=2; echo "$?"; ls cut
mkdir keep; echo mine > keep/a; tar -xkf a.tar -C keep --strip-components=1 t/a t/block; echo "$?"; cat keep/a; ls keep
tar -xf a.tar -C keep --strip-components=1 t/a; cat keep/a
echo "-- packed"
tar -czf a.tgz --sort=name t; tar -tzf a.tgz | wc -l; tar -tf a.tgz | head -n 2; tar caf b.tar.gz t/a; gzip -t b.tar.gz; echo "$?"; tar tzf - < b.tar.gz; cat b.tar.gz | tar xzOf -
tar -tzf a.tar > /dev/null; echo "$?"; gzip -dc a.tgz | tar -t | tail -n 1 | wc -c
echo "-- through a pipe"
mkdir p; tar -c --sort=name -C t a sub -C sub deep | tar -xvC p; echo "$?"; find p | sort
echo "-- names"
tar -cf n.tar --no-recursion t t/sub; tar -tf n.tar; printf 't/a\nt/zero\n' > names; tar -cT names | tar -t
mkdir odd; printf 1 > "odd/$(printf 'new\nline')"; printf 2 > 'odd/back\slash'; printf 3 > "odd/$(printf 'tab\there')"; tar -cf o.tar odd; tar -tf o.tar | sort; mkdir oo; tar -xf o.tar -C oo; ls oo/odd | wc -l; diff -r odd oo/odd && echo same
(cd t && tar -cf ../dot.tar --sort=name .); tar -tf dot.tar | head -n 3; mkdir d; tar -xf dot.tar -C d; diff -r t d && echo same
tar -cf up.tar "$PWD/t/a"; tar -tf up.tar | sed "s|${PWD#/}|PWD|"; (cd t/sub; tar -cf ../../up2.tar ../a ../../t/zero); tar -tf up2.tar
echo "-- mistakes"
tar -cf m.tar nothing t/a; echo "$?"; tar -tf m.tar; tar -cf e.tar; echo "$?"; tar -tf nothing.tar; echo "$?"; tar -f a.tar; echo "$?"; tar -cxf a.tar; echo "$?"
echo this is no archive > no.tar; tar -tf no.tar; echo "$?"; seq 1 5000 > no.tar; tar -tf no.tar; echo "$?"
head -c 30000 a.tar > cut.tar; tar -tf cut.tar > /dev/null; echo "$?"
head -c 10240 /dev/zero > z.tar; tar -tf z.tar; echo "$?"
echo "-- there already"
mkdir w; mkdir w/t; echo old > w/t/a; cp w/t/a w/other; tar -xf a.tar -C w t/a t/zero; cat w/t/a w/other
ln -sf ../other w/t/zero; tar -xf a.tar -C w t/zero; ls -l w/t/zero | cut -c1-10; cat w/other
mkdir w/t/block; tar -xf a.tar -C w t/block; echo "$?"; rmdir w/t/block
