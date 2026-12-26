# fr.sh SEED [ONLY] [LINES] [WIDTH]: made-up forms, what they send
sed "s/SEED/$1/;s/ONLY==r/${2:--1}==r/" /tmp/w/idl/t/fr.html > /tmp/w/idl/t/fr_$1.html; bash /tmp/w/idl/tool/two.sh /tmp/w/idl/t/fr_$1.html 0 > /dev/null
cd /tmp/w/idl; diff <(grep -v "^The specified value" qa.txt) <(grep -v "^The specified value" qb.txt) > qe.txt; head -${3:-12} qe.txt | cut -c1-${4:-400}; wc -l < qe.txt
