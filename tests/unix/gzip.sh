# gzip, gunzip, zcat
seq 1 20000 > numbers; printf 'one\ntwo\n' > small; : > empty; touch -d 2024-05-06T07:08:09Z numbers small; chmod 640 small
echo "-- there and back"
gzip numbers small empty; echo "$?"; ls
stat -c '%a %Y' small.gz numbers.gz
zcat numbers.gz | cmp - <(seq 1 20000) && echo same
gunzip small.gz numbers.gz empty.gz; echo "$?"; ls; cat small; stat -c '%a %s %Y' small numbers empty | head -n 2
echo "-- a stream"
cat small | gzip | gunzip
gzip -c small | gzip -d
gzip < numbers | gzip -dc | tail -n 1
gzip -c small small | zcat
{ gzip -c small; gzip -c empty; gzip -c small; head -c 512 /dev/zero; } | zcat; echo "$?"
{ gzip -c small; echo more; } | gzip -dc; echo "$?"
echo "-- each level"
for n in 1 2 3 4 5 6 7 8 9; do gzip -$n -c numbers | zcat | cmp - numbers && echo "$n"; done
[ "$(gzip -9c numbers | wc -c)" -lt "$(gzip -1c numbers | wc -c)" ] && echo smaller
echo "-- names"
gzip -k small; ls s*; gzip small < /dev/null; echo "$?"; gzip -f small; ls s*
cp small.gz other.gz; gunzip -k other.gz; ls o* s*; rm other; gunzip -N other.gz; echo "$?"; ls o* s*
gzip -S .packed small; ls s*; gunzip small.packed; echo "$?"; gunzip -S .packed small.packed; ls s*
tar=$(gzip -c small | wc -c); [ "$tar" -gt 20 ] && echo long enough
gzip -c small > a.tgz; gunzip a.tgz; ls a*
gzip small.gz; echo "$?"; touch x.gz; gzip x.gz; echo "$?"; gunzip nothing; echo "$?"; gunzip numbers; echo "$?"
echo "-- directories"
mkdir -p d/e; cp small d/1; cp small d/e/2; gzip d; echo "$?"; gzip -r d; echo "$?"; find d -type f | sort; gunzip -r d; find d -type f | sort
echo "-- damaged"
gzip -kf numbers; gzip -t numbers.gz; echo "$?"
head -c 20000 numbers.gz > cut.gz; gzip -t cut.gz; echo "$?"; gunzip cut.gz; echo "$?"; ls cut*
{ head -c 3000 numbers.gz; printf 'XXXX'; tail -c +3005 numbers.gz; } > bad.gz; gzip -t bad.gz; echo "$?"; zcat bad.gz > /dev/null; echo "$?"
{ head -c -8 numbers.gz; printf '12345678'; } > sum.gz; gzip -t sum.gz; echo "$?"
echo text > plain.gz; gzip -t plain.gz; echo "$?"; zcat plain.gz; echo "$?"; zcat -f plain.gz; echo "$?"
gzip -t x.gz; echo "$?"
echo "-- a link"
ln -s small link; gzip link; echo "$?"; gzip -c link | zcat | head -n 1; ls -l link | cut -c1-10
