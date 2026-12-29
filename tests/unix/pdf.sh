# pdftotext, pdfinfo, pdftoppm, pdfunite and pdfseparate with the documents of tests/pdf, beside those of Poppler
given=${0%/*}/../pdf/files
words() { sed 's/ﬁ/fi/g; s/ﬂ/fl/g' | tr -s ' \t\n\f' '\n\n\n\n' | sort | uniq -c; }
echo "-- what is known about a document"
for f in colors frames letter letters packed paper paths pictures; do echo "= $f"; pdfinfo -f 1 -l 9 -box "$given/$f.pdf"; echo "$?"; done
pdfinfo "$given/paths.pdf"; pdfinfo -isodates "$given/letters.pdf" | grep Date; pdfinfo -rawdates "$given/letters.pdf" | grep Date
pdfinfo -custom "$given/letters.pdf"; pdfinfo -dests "$given/paper.pdf"; pdfinfo -dests "$given/frames.pdf"; pdfinfo -url "$given/paths.pdf"; pdfinfo -meta "$given/paths.pdf"; pdfinfo - < "$given/frames.pdf" | tail -n 1
echo "-- locks"
for f in rc4-40 rc4-128 aes-128 aes-256; do
    pdfinfo -upw open "$given/locked-$f.pdf" | grep Encrypted; pdfinfo -opw owner "$given/locked-$f.pdf" | grep Title
    pdftotext -upw open "$given/locked-$f.pdf" - | words; pdftotext -upw wrong "$given/locked-$f.pdf" - 2> /dev/null; echo "$?"; pdftotext "$given/locked-$f.pdf" - 2> /dev/null; echo "$?"
done
pdftotext "$given/locked-owner.pdf" - | words
echo "-- text"
for f in paper letter paths frames; do echo "= $f"; pdftotext "$given/$f.pdf" - | words; pdftotext -layout "$given/$f.pdf" - | words; done
pdftotext -layout -f 2 -l 2 "$given/paper.pdf" - | sed -n '/Whale/,/Porpoise/p' | tr -s ' '
cp "$given/frames.pdf" .; pdftotext frames.pdf; echo "$?"; words < frames.txt; pdftotext -f 3 -l 4 frames.pdf other; tr -cd '\f' < other | wc -c; pdftotext -nopgbrk frames.pdf other; tr -cd '\f' < other | wc -c
pdftotext -eol dos -l 1 frames.pdf - | grep -c "Above$(printf '\r')"; pdftotext -x 0 -y 0 -W 100 -H 60 -l 1 frames.pdf - | words; pdftotext -r 144 -x 0 -y 100 -W 200 -H 140 -l 1 frames.pdf - | words
echo "-- pictures"
size() { for i in "$@"; do echo "$i $(head -c 15 "$i" | head -n 2 | tr '\n' ' ') $(wc -c < "$i")"; done; }
pdftoppm -r 36 frames.pdf a; size a-*; pdftoppm -r 36 -cropbox -f 2 -l 2 frames.pdf b; size b-*; pdftoppm -r 36 -gray -o frames.pdf c; size c-*; pdftoppm -r 36 -mono -e frames.pdf d; size d-*
pdftoppm -scale-to 100 -singlefile frames.pdf e; size e.*; pdftoppm -scale-to-x 90 -scale-to-y -1 -l 1 frames.pdf f; size f-*; pdftoppm -scale-to-x 90 -scale-to-y 30 -l 1 frames.pdf g; size g-*; pdftoppm -r 72 -x 10 -y 20 -W 30 -H 40 -l 1 frames.pdf h; size h-*; pdftoppm -r 72 -sz 25 -l 1 frames.pdf i; size i-*
pdftoppm -l 1 "$given/letters.pdf" j; size j-*; pdftoppm -r 20 -l 1 frames.pdf | head -n 2; pdftoppm -r 36 -png -l 1 frames.pdf k; head -c 24 k-1.png | od -An -tx1; pdftoppm -r 36 -f 9 frames.pdf l 2> /dev/null; echo "$?"
echo "-- joining and separating"
mkdir j; cd j
short() { pdfinfo -f 1 -l 99 "$1" | grep '^Page'; pdftotext "$1" - | words; }
pdfunite "$given/letter.pdf" "$given/frames.pdf" "$given/letter.pdf" all.pdf; echo "$?"; short all.pdf; pdftoppm -r 36 all.pdf p; size p-*
pdfseparate all.pdf page-%d.pdf; echo "$?"; ls page-*; for i in page-*; do short "$i"; done
pdfseparate -f 2 -l 3 all.pdf %03d.pdf; echo "$?"; pdfseparate -l 1 all.pdf first.pdf; echo "$?"; pdfseparate -f 4 all.pdf to-%d.pdf; echo "$?"; ls; short 002.pdf
pdfunite page-3.pdf page-1.pdf back.pdf; echo "$?"; short back.pdf
pdfseparate all.pdf none.pdf 2> /dev/null; echo "$?"; pdfseparate nothing.pdf %d.pdf 2> /dev/null || echo no; pdfseparate all.pdf no/%d.pdf 2> /dev/null; echo "$?"; pdfunite all.pdf 2> /dev/null; echo "$?"; ls | wc -l
cd ..; rm -r j
echo "-- what cannot be"
pdfinfo nothing.pdf 2> /dev/null; echo "$?"; echo hello > no.pdf; pdfinfo no.pdf 2> /dev/null; echo "$?"; pdftotext no.pdf 2> /dev/null; echo "$?"; pdftoppm no.pdf m 2> /dev/null; echo "$?"; pdftotext frames.pdf no/where 2> /dev/null; echo "$?"; pdfinfo -nothing frames.pdf > /dev/null 2>&1; echo "$?"; ls
