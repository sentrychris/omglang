import subprocess,random,sys
r=random.Random(int(sys.argv[1])); N=int(sys.argv[2]); pick=r.choice
def data():
    k=r.randint(0,8); s=''
    for _ in range(k):
        s+=pick(['a','bb','c d','"q r"',"'s  t'",'\\ x','\\\\','\\n','é','END','{}','-n','x"y z"w','""',"''",'0','false','a\\\nb'])+pick([' ','\n','\n','\t','  ',' \n','\n\n','\n ',''])
    if r.random()<.05: s+=pick(['"open',"'",'"a\nb"','\\'])
    if r.random()<.2: s=s.replace('\n','\0')
    return s.encode()
def opts():
    a=[]
    m=r.random()
    if m<.25: a+=['-n',str(r.randint(1,4))]
    elif m<.45: a+=['-L',str(r.randint(1,3))]
    elif m<.6: a+=[pick(['-I{}','-i','-IX','--replace'])]
    elif m<.65: a+=['-l']
    elif m<.7: a+=['-n1','-I{}']
    elif m<.75: a+=['-n2','-L1']
    if r.random()<.15: a+=['-0']
    if r.random()<.15: a+=['-d',pick([',','\\n','a','\\x20','\\0','\\040'])]
    if r.random()<.15: a+=['-r']
    if r.random()<.15: a+=['-s',str(r.randint(10,40))]
    if r.random()<.1: a+=['-x']
    if r.random()<.1: a+=['-E','END']
    if r.random()<.1: a+=['-t']
    return a
def cmd():
    return pick([[],['echo'],['printf','[%s]'],['printf','<%s>\\n','{}','X{}Y'],['echo','a','{}','b'],['sh','-c','echo "$# $*"','sh'],['sh','-c','exit 1'],['sh','-c','exit 255'],['sh','-c','kill -9 $$'],['sh','-c','cat'],['nosuch'],['/etc/passwd'],['sh','-c','echo $1; test "$1" = a','sh','{}'],['-n','echo']])
ENV={'PATH':'/usr/bin:/bin','LC_ALL':'C.UTF-8'}
bad=0; import collections; C=collections.Counter()
for i in range(N):
    d=data(); a=opts()+cmd()
    q=[subprocess.run([b,*a],input=d,capture_output=True,env=ENV) for b in ('/usr/bin/xargs','/tmp/ub/xargs')]
    C[q[0].returncode]+=1
    if (q[0].returncode,q[0].stdout)!=(q[1].returncode,q[1].stdout):
        bad+=1
        if bad<=12: print('---',a,d); [print('  ',x.returncode,x.stdout,x.stderr[:150]) for x in q]
print('xargs',N,'different',bad,dict(C))
