# q.sh PAGE: both, without what Chromium says of values
bash /tmp/w/idl/tool/two.sh $1 0 > /dev/null; cd /tmp/w/idl; grep -v "^The specified value" qa.txt > q1.txt; diff q1.txt <(grep -v "^The specified value" qb.txt) > qe.txt; head -${2:-10} qe.txt | cut -c1-200; wc -l < q1.txt; wc -l < qe.txt
