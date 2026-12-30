import random,json,sys
r=random.Random(int(sys.argv[1]))
for i in range(int(sys.argv[2])):
    k=r.choice(['words','dedent','dist','diff','size'])
    j=lambda p,n: ''.join(r.choice(p) for _ in range(r.randrange(n)))
    if k=='words': x=[k,j(['a','b c','"',"'",'\\',' ','\t','é','$x','*','\n','\\"','""',"''",'#','=','~','\r'],9),0]
    elif k=='dedent': x=[k,j(['a',' ','  ','\t','\n','\n','\r\n','é','    b\n','  c'],12),r.choice(['  ','> '])]
    elif k=='dist': x=[k,j('abc0129é',9),j('abc0129é',9)]
    elif k=='diff': x=[k,[r.choice('abcd') for _ in range(r.randrange(14))],[r.choice('abcd') for _ in range(r.randrange(14))]]
    else: x=[k,j(['1','2','.','5','0',' ','k','K','iB','B','M','m','s','h','d','w','ms','min','-','e','T','G',' h','999999999','é'],7),0]
    print(json.dumps(x))
