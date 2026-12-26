# one.sh SEED KIND: a case with its ticks, both browsers
bash /tmp/w/ev/sg.sh $1 1 $2 $1 >/dev/null; for f in qa qb; do sed 's/; |/ |/g; s/|[0-9]* \(|[0-9]* \)*\(|[0-9]*\)/\2/g' /tmp/w/idl/$f.txt | cut -c1-900; done
