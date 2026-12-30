import csv,io,json,sys,collections
csv.field_size_limit(10**9)
c=collections.Counter(); shown=0
for a,b in zip(open(sys.argv[1]),open(sys.argv[2])):
    t,d=json.loads(a); got,again,same,lines=json.loads(b)
    c['n']+=1
    if not same: c['pieces differ']+=1; print('PIECES',repr(t),repr(d),got) if c['pieces differ']<4 else 0
    if again is False: c['round trip']+=1; print('ROUND',repr(t),repr(d),got) if c['round trip']<4 else 0
    s=t[1:] if t.startswith('\ufeff') else t
    try:
        rd=csv.reader(io.StringIO(s,newline=''),delimiter=d,strict=True); want=[]
        wl=[]; last=0
        for row in rd: want.append(row or ['']); wl.append(last+1); last=rd.line_num
    except csv.Error as e: want='E '+str(e); 
    if isinstance(want,str):
        c['err']+=1
        if not isinstance(got,str): c['python refuses']+=1; print('PYREF',repr(t),repr(d),want,got) if c['python refuses']<6 else 0
    else:
        if got!=want: c['differ']+=1; print('DIFF',repr(t),repr(d),want,got) if c['differ']<9 else 0
        elif wl!=lines: c['lines']+=1; print('LINES',repr(t),wl,lines) if c['lines']<4 else 0
print(dict(c))
