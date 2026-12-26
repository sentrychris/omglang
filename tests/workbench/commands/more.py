def ranges():
    o=[]
    for _ in range(r.randint(1,3)):
        a=r.randint(1,7); b=r.randint(a,9)
        o.append(pick(['%d'%a,'%d-'%a,'-%d'%b,'%d-%d'%(a,b)]))
    return pick([',',',',' ']).join(o)
@gen
def cut():
    z=r.random()<.05
    m=pick('bcfff')
    files=fs(2,alph=pick(['ab:','a\t b,','a:']+(['é:a'] if m!='c' else [])),w=14,lines=6,sep='\0' if z else '\n')
    a=['-'+m,ranges()]
    if m=='f':
        if r.random()<.8: a+=['-d',pick([':','a',' ',','])]
        if r.random()<.3: a+=['-s']
    if r.random()<.2: a+=['--complement']
    if r.random()<.2: a+=['--output-delimiter='+pick(['+','::','ab',''])]
    if z: a+=['-z']
    a+=pick([[],['f0'],['f0','f1'],['-','f1'],['nofile','f1']])
    return a,files,textf(5,alph='a:\t ',w=9).encode()
@gen
def cmp():
    x=pick([textf(30).encode(),rb(60)]); y=bytearray(x)
    for _ in range(pick([0,0,1,1,2,9])):
        if y: y[r.randrange(len(y))]=r.randrange(256)
    if r.random()<.3: y=y[:r.randint(0,len(y))]
    if r.random()<.1: y+=b'more\n'
    a=flags('bls',.3)
    if r.random()<.2: a+=['-n',str(r.randint(0,70))]
    if r.random()<.2: a+=['-i',pick(['%d','%d:2','%d:0'])%r.randint(0,9)]
    a+=pick([['f0','f1'],['f0','f1'],['f0'],['f0','-'],['-','f1'],['f0','nofile'],['f0','f1','3'],['f0','f1','3','2']])
    return a,{'f0':x,'f1':bytes(y)},bytes(y)

def trset(cls=True):
    o=''
    for _ in range(r.randint(1,3)):
        o+=pick(['a','b','ab','a-c','A-C','0-9','\\n','\\t','\\\\','\\061','[:lower:]','[:upper:]','[:digit:]','[:space:]','[:alnum:]','[:punct:]','[=a=]','x','-','[b*3]','[c*]','[a*010]','!-/','\\101-\\103','[',']','[:','a-'][:None if cls else 7])
    return o
@gen
def tr():
    f=textf(8,alph='abcABC019 \t!-/[]:*=\\xyz',w=14).encode()
    m=r.random()
    if m<.6: a=flags('cs',.25)+flags('t',.15)+[trset(),trset()]
    elif m<.7: a=flags('c',.4)+['-ds',trset(),trset()]
    elif m<.85: a=flags('cC',.3)+['-d',trset()]
    else: a=flags('c',.3)+['-s',trset()]
    if m<.2: a=[pick(['[:lower:]','[:upper:]','a-z','A-Z','abc']),pick(['[:lower:]','[:upper:]','a-z','A-Z','xy'])]
    return a,{},f
@gen
def date():
    f=''
    for _ in range(r.randint(1,4)):
        c=pick('aAbBcCdDeFgGhHIjklmMnNpPqrRsStTuUVwWxXyYzZ%')
        f+=('%'+pick(['','','','','-','_','0','^','#','^#'])+pick(['','','','3','5','12'])+c) if c!='%' else '%%'+pick(['',' ','x'])
    if r.random()<.3: f+=pick(['%:z','%::z','%:::z','%-:z','%_:z','%Q','%','%Ey','%Od','%:x','%8z','%-z','%_z','%_10z'])
    t=r.randint(-3*10**9,8*10**9)
    ENV['TZ']=pick(['UTC','Europe/Berlin','America/New_York','Asia/Kolkata','Australia/Lord_Howe','America/St_Johns'])
    return ['-d','@%d.%03d'%(t,r.randint(0,999)),'+'+f],{},b''
def mutate(ls,alph,w):
    ls=list(ls)
    for _ in range(r.randint(0,8)):
        k=r.random(); i=r.randint(0,len(ls))
        if k<.35: ls[i:i]=[words(alph,w) for _ in range(r.randint(1,3))]
        elif k<.7: del ls[i:i+r.randint(1,3)]
        elif ls:
            i=min(i,len(ls)-1)
            if k<.9: ls[i]=words(alph,w)
            else: ls[i]=pick([ls[i]+' ',' '+ls[i],ls[i].upper(),ls[i].replace(' ','\t'),ls[i]+'\r'])
    return ls
def diffopts():
    a=[]
    m=r.random()
    if m<.3: a=[pick(['-u','-U0','-U1','-U2','-u5'])]
    elif m<.45: a=[pick(['-c','-C1','-C0'])]
    elif m<.55: a=['-e']
    elif m<.62: a=['-n']
    elif m<.72: a=['-y']+(['-W',str(pick([20,40,41,60,79]))] if r.random()<.7 else [])+flags('t',.3)+(['--left-column'] if r.random()<.2 else [])+(['--suppress-common-lines'] if r.random()<.2 else [])
    a+=flags('bwiBEZ',.08)+flags('d',.1)+flags('sq',.03)+flags('T',.05)
    if '-y' not in a: a+=flags('t',.05)
    if r.random()<.08: a+=['-I',pick(['^a','b$','^$'])]
    if r.random()<.1 and '-y' not in a and '-e' not in a and '-n' not in a: a+=[pick(['-p','-Fa'])]
    if r.random()<.05: a+=['--strip-trailing-cr']
    return a
@gen
def diff():
    alph=pick(['ab','abc','a b\t','aA b']); w=pick([1,1,2,3,12])
    x=[words(alph,w) for _ in range(r.randint(0,pick([5,30,30,150])))]
    y=mutate(x,alph,w)
    f=lambda ls: '\n'.join(ls)+('\n' if ls and r.random()<.93 else '')
    files={'f0':f(x).encode(),'f1':f(y).encode()}
    a=diffopts()
    a+=['--label','x','--label','y']
    return a+pick([['f0','f1']]*8+[['f0','-']]),files,files['f1']
@gen
def diffdir_():
    files={}
    def tree(d,depth):
        for n in ['a.c','b.txt','c','d d','e.o','f']:
            if r.random()<.6:
                if depth<2 and r.random()<.3: files[d+'/'+n]=None; tree(d+'/'+n,depth+1)
                else: files[d+'/'+n]=pick([b'x\n',b'x\ny\n',b'',b'a\0b',b'y'])
    files['p']=None; files['q']=None; tree('p',0); tree('q',0)
    a=flags('rN',.6)+flags('qs',.2)+pick([[],[],['-u'],['-c'],['-e'],['-y']])
    if r.random()<.2: a+=['-x',pick(['*.o','a*','[cd]','?'])]
    if r.random()<.05: a+=['-S','c']
    if '-u' in a or '-c' in a: a+=['-L','x','-L','y']
    k=sorted(files)
    return a+pick([['p','q']]*5+[[pick(k),pick(k)],['p',pick(k)],[pick(k),'q'],['nofile','q'],['p/a.c','nofile']]),files,b''
gens['diffdir']=gens.pop('diffdir')
NOE=os.environ.get('NOE')
def sre(ext):
    def atom():
        return pick(['a','b','x','.','[ab]','[^a]','[^ab ]','[[:upper:]]','[[:alpha:]]*','é','[/]','[]a]','\\.','\\w','\\W','\\s','\\S','x*','a*','.*','b\\?' if not ext else 'b?','a\\+' if not ext else 'a+','a\\{1,2\\}' if not ext else 'a{1,2}','','\\bx','a\\b','\\<','\\>','A','1'])
    k=r.randint(1,3); s=''
    for _ in range(k):
        t=atom()
        if r.random()<.25: t=('(%s)' if ext else '\\(%s\\)')%(t+atom())
        s+=t
    if r.random()<.12: s='^'+s
    if r.random()<.12: s+='$'
    if r.random()<.07: s+=('|' if ext else '\\|')+atom()
    return s
def ngroups(s,ext):
    i=0;n=0
    while i<len(s):
        if s[i]=='\\':
            if not ext and s[i+1:i+2]=='(': n+=1
            i+=2; continue
        if s[i]=='[':
            j=s.find(']',i+2)
            i=j+1; continue
        if ext and s[i]=='(': n+=1
        i+=1
    return n
def saddr(ext,second=False):
    m=r.random()
    if second and m<.2: return pick(['+','~'])+str(r.randint(0,4))
    if m<.5: return str(r.randint(1,9))
    if m<.6: return '$'
    if m<.7 and not second: return '%d~%d'%(r.randint(0,4),r.randint(0,4))
    if m<.75: s=sre(ext).replace('/','q').replace(',',''); return '\\,%s,'%s
    s=sre(ext).replace('/','\\/') if r.random()<.5 else sre(ext)
    return '/%s/'%s+pick(['','','','I','M'] if s else [''])
def scmd(ext,labels,depth=0):
    a=''
    if r.random()<.55:
        a=saddr(ext)
        if r.random()<.35:
            a+=pick([',',' , '])+saddr(ext,True)
            if r.random()<.1: a='0,/%s/'%pick(['a','x','^$','b*'])
    if r.random()<.12: a+=pick(['!','! '])
    m=r.random()
    if m<.4:
        s=sre(ext); g=ngroups(s,ext); d=pick('///,|#') if ext is False or True else '/'
        if d in s.replace('\\'+d,''): d='%'
        if d=='|' : d='/' if '/' not in s else '%'
        rep=''.join(pick(['X','&','[&]','\\n','\\t','','-','\\L','\\U','\\u','\\l','\\E','é','\\&','\\x41','a']+['\\%d'%r.randint(1,g)]*4 if g else ['X','&','<&>','\\n','','\\U&','\\u&','\\L&\\E!','q']) for _ in range(r.randint(0,4)))
        fl=pick(['','','g','g','p','2','2g','3','i','I','gI','w out','m','Mg','gp'])
        return a+'s'+d+s+d+rep+d+fl,('\n' if 'w' in fl else None)
    if m<.5: return a+pick('pdnNDPgGhHx=lzF'),None
    if m<.7: return a+pick('pddnNNDDPgGhHx=l'),None
    if m<.76: return a+pick(['a','i','c'])+pick(['foo',' foo','\\\nfoo','\\\n  foo\\\nbar','\\  foo','  a\\tb']),'\n'
    if m<.8: 
        x=r.sample('abxé1 A',3); y=[pick('xyzQ é') for _ in x]
        return a+'y/%s/%s/'%(''.join(x),''.join(y)),None
    if m<.84: return a+pick(['q','Q','q5','Q3']) if ',' not in a else a+'p',None
    if m<.88: return a+pick(['r f1','r nofile','R f1','w out','W out2','w /dev/stdout']),'\n'
    if m<.93 and depth<2:
        b=''
        for _ in range(r.randint(0,3)):
            c,e=scmd(ext,labels,depth+1); b+=c+(e or pick([';','\n',' ; ']))
        return a+pick(['{','{ '])+b+'}',None
    if labels: return a+pick('btT')+pick(labels+['']),None
    return a+pick('ltT') if False else a+'l 5',None
@gen
def sed():
    ext=r.random()<.4
    labels=pick([[],[],[],['a'],['a','end']])
    parts=[]
    for _ in range(r.randint(1,5)):
        c,e=scmd(ext,labels); parts.append((c,e or pick([';','\n',';',' ;'])))
    for l in labels:
        k=r.randint(0,len(parts)) if l=='end' else len(parts)
        parts.insert(k,(':'+l,'\n'))
    # loops can be endless: labels go behind, so only jumps forward, except D
    s=''.join(c+e for c,e in parts)
    if r.random()<.5: s=s.rstrip('\n; ') or s
    a=flags('n',.3)+(['-E'] if ext else [])+flags('s',.1)+(['-z'] if r.random()<(.3 if NOE=='z' else .05) else [])+(['--posix'] if r.random()<.0 else [])
    if r.random()<.15: a+=[pick(['-i','-i.bak','-ibak_*'])]
    a+=['-e',s]
    alph='aabbxx A1é./'
    files={k:textf(9,alph=alph,w=pick([3,6,12])).encode() for k in ('f0','f1','f2')}
    if any(x.startswith('-i') for x in a): k=r.randint(1,3)
    else: k=r.randint(0,3)
    i=textf(9,alph=alph).encode()
    if NOE: files={k:v.replace('é'.encode(),b'e') for k,v in files.items()}; i=i.replace('é'.encode(),b'e')
    if NOE=='z': files={k:v.replace(b'\n',b'\0',v.count(b'\n')//2) for k,v in files.items()}
    return a+r.sample(['f0','f1','f2'],k)+(['nofile'] if r.random()<.04 else []),files,i
# --- awk
def aws(): return pick(['""','"a"','"b"','"ab"','"10"','"9"','" 5 "','"1e2"','"0x1"','"+3"','"."','"A"','"3x"','"-0"','".5"','"abab"','"a b"','"B"'])
def anum(): return pick(['0','1','2','3','10','-1','1.5','1e3','3.14159','100000','1234567','0.1','1e-5','7','1e18','.25','255','65'])
def avar(): return pick(['x','y','z','n','s'])
def aidx(d): return pick([anum(),avar(),aws(),aexp(d-1),'i, '+avar()])
def aplace(d):
    k=r.random()
    if k<.6: return avar()
    if k<.75: return pick(['arr','brr'])+'['+aidx(d)+']'
    return '$'+pick(['1','2','3','0','NF','(NF+1)','4','n%4' if 0 else '2'])
def are(): return '/'+pick(['a','b+','^a','b$','[ab]','a|b','^$','.','(a)(b)?','a*','[0-9]+','[^a]','\\.','a{2}','(ab)+','^[ \\t]+','[[:alpha:]]+','x*','b?$','\\<a','b\\>','[0-9.]+','a.b','(a|ab)(b|c)*','B'])+'/'
def aexp(d):
    if d<=0: return pick([anum,anum,aws,avar,avar,lambda:aplace(0),lambda:pick(['$1','$2','$3','$0','NF','NR','$NF','FNR'])])()
    k=r.random()
    if k<.2: return aexp(d-1)+pick([' + ',' - ',' * ',' - ',' % ',' ^ ',' / '])+aexp(d-1)
    if k<.32: return aexp(d-1)+' '+aexp(d-1)
    if k<.44: return '('+aexp(d-1)+pick([' < ',' <= ',' == ',' != ',' > ',' >= '])+aexp(d-1)+')'
    if k<.5: return '('+aexp(d-1)+pick([' && ',' || '])+aexp(d-1)+')'
    if k<.54: return pick(['!','-','+','- '])+aexp(d-1)
    if k<.58: return '('+aexp(d-1)+' ? '+aexp(d-1)+' : '+aexp(d-1)+')'
    if k<.63: return '('+aplace(d)+pick(['++','--'])+')'
    if k<.67: return pick(['++','--'])+aplace(d)
    if k<.71: return '('+aplace(d)+pick([' = ',' += ',' -= ',' *= '])+aexp(d-1)+')'
    if k<.76: return pick([aexp(d-1),avar(),'$1'])+pick([' ~ ',' !~ '])+pick([are(),are(),aws()])
    if k<.79: return '(('+aidx(0)+') in '+pick(['arr','brr'])+')'
    if k<.82: return '('+aexp(d-1)+')'
    return afun(d)
def afun(d):
    e=lambda: aexp(d-1)
    return pick([lambda:'length('+e()+')',lambda:'substr('+e()+', '+e()+')',lambda:'substr('+e()+', '+e()+', '+e()+')',lambda:'index('+e()+', '+e()+')',
      lambda:'toupper('+e()+')',lambda:'tolower('+e()+')',lambda:'int('+e()+')',lambda:'split('+e()+', '+pick(['arr','brr'])+pick(['',', '+are(),', '+aws()])+')',
      lambda:pick(['sub','gsub'])+'('+pick([are(),are(),aws()])+', '+pick([aws(),'"[&]"','"\\\\&"','"x&y&"','"\\\\\\\\&"','"\\\\\\\\\\\\&"',e()])+pick(['',', '+aplace(0),', '+aplace(0)])+')',
      lambda:'match('+e()+', '+are()+pick(['',', brr'])+')',lambda:'gensub('+are()+', '+pick([aws(),'"<\\\\1>"','"\\\\2\\\\0"','"[&]"'])+', '+pick(['"g"','1','2','"G"',e()])+pick(['',', '+e()])+')',
      lambda:'sprintf('+afmt()+')',lambda:'f('+e()+', '+e()+')',lambda:'g('+e()+', arr)',lambda:'length('+pick(['arr','brr'])+')',lambda:'sqrt('+anum().lstrip('-')+')',lambda:'exp('+pick(['1','0','2'])+')',
      lambda:'atan2('+anum()+', '+anum()+')',lambda:'strtonum('+aws()+')',lambda:'and(12, '+pick(['5','10'])+')'])()
def afmt():
    n=r.randint(1,3); f=''; a=[]
    for _ in range(n):
        c=pick('dsdsfgexocuiEGX')
        w=pick(['','','','5','10','*']); p=pick(['','','','.2','.0','.','.*'])
        f+=pick(['','|',' '])+'%'+pick(['','','-','0','+',' ','#','-0'])+w+p+c
        if w=='*': a.append(pick(['5','-7','0','12']))
        if p=='.*': a.append(pick(['2','0','-1','5']))
        a.append(pick(['65','"ab"','66','$1 "x"']) if c=='c' else pick(['0','1','7','12','255','-3']) if p in('.0','.','.*') and c in 'dxoiuX' else aexp(0))
    return '"'+f+'", '+', '.join(a)
def ast(d,fn=False):
    k=r.random(); e=lambda q=2: aexp(r.randint(0,q))
    if d<=0 or k<.3:
        return pick([lambda:'print '+pick(['',e(),e()+', '+e(),'('+e()+', '+e()+')']),lambda:'printf '+afmt()+pick(['',' "\\n"' if 0 else '']),lambda:aplace(1)+pick([' = ',' = ',' += ',' /= ',' ^= ',' %= '])+e(),
          lambda:'print '+e()+', '+e()+', '+e(),lambda:aplace(1)+'++',lambda:afun(1),lambda:pick(['arr','brr'])+'['+aidx(1)+'] = '+e(),lambda:'delete '+pick(['arr','brr'])+pick(['','['+aidx(1)+']'])])()
    if k<.45: return 'if ('+e()+') '+(lambda q: q+(pick(['',(' else ' if q.endswith('}') else '; else ')+ast(d-1,fn)])))(ast(d-1,fn))
    if k<.55: return 'for (i = 0; i < '+pick('2345')+'; i++) '+ast(d-1,fn)
    if k<.6: return 'i = 0; while (i++ < 3) '+ast(d-1,fn)
    if k<.63: return 'i = 0; do { '+ast(d-1,fn)+'; i++ } while (i < 3)'
    if k<.7: return '{ '+ast(d-1,fn)+'; '+ast(d-1,fn)+' }'
    if k<.76: return 'PROCINFO["sorted_in"] = "'+pick(['@ind_str_asc','@ind_num_asc','@val_str_asc','@val_num_desc','@ind_str_desc','@ind_str_asc'])+'"; for (k in '+pick(['arr','brr'])+') '+pick(['print k','{ printf "%s ", k; '+ast(d-1,fn)+' }','s = s k'])
    if k<.79: return pick(['next','exit','exit 3','getline','getline x','getline x < "f1"','NF = '+pick('0123'),'NF++','$0 = '+e(),'$0 = '+e(),'OFS = "-"','FS = '+pick(['"a"','","','" "','"[ab]"','""','"\\t"']),'CONVFMT = "%.2g"','IGNORECASE = 1','"echo a b; echo c" | getline','"echo a b" | getline y','break' if 0 else 'next','SUBSEP = ":"','ORS = "!\\n"'])
    if k<.82: return 'print '+e()+pick([' > ',' >> '])+'"out"'
    if k<.85: return 'n = asort(arr); for (i = 1; i <= n; i++) printf "%s,", arr[i]'
    if k<.88: return 'switch ('+e()+') { case '+pick([anum(),aws(),are()])+': '+ast(d-1,fn)+'; break; case '+pick([anum(),aws()])+': '+ast(d-1,fn)+'; default: '+ast(d-1,fn)+' }'
    return '{ '+ast(d-1,fn)+'; '+ast(d-1,fn)+'; '+ast(d-1,fn)+' }'
@gen
def awk():
    pr=[]
    for _ in range(r.randint(1,3)):
        c=pick(['BEGIN','END','','','','NR == 2','NR==1,NR==3',are(),are()+','+are(),aexp(1),aexp(1)])
        b='{ '+'; '.join(ast(r.randint(0,2)) for _ in range(r.randint(1,3)))+' }'
        if c in ('BEGIN','END'):
            import re as R
            b=R.sub(r'\bnext\b','exit',b)
        pr.append(c+' '+b)
    prog='\n'.join(pr)
    if 'f(' in prog: prog+='\nfunction f(a, b,  x) { x = a; '+pick(['return a b','return a + b','if (a > b) return a; return b','a = b; return x'])+' }'
    if 'g(' in prog: prog+='\nfunction g(a, t,  i, c) { t[a]++; for (i in t) c++; return c }'
    files={'f%d'%i:textf(6,alph=pick(['ab  ','ab 1','0123. ','ab,1 \t','abcABC .','a ,']),w=12,nl=r.random()<.9).encode() for i in range(2)}
    o=[]
    if r.random()<.25: o+=['-F'+pick([',','a','[ab]','a|b','\\t',' ','b+','|','1'])]
    if r.random()<.1: o+=['-v',pick(['x=5','OFS=:','y=a b','RS=','RS=a','RS=[ab]','n=3x','ORS=;','RS=b+'])]
    return o+[prog]+pick([['f0'],['f0','f1'],['f0','x=3','f1'],['-'],[]]),files,textf(6,alph='ab 12',w=8).encode()
