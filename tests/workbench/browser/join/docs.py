import re,subprocess,os
R='/tmp/w/join/'
def hunks(s): return re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
p=R+'docs/11-browser.md'; s=open(p).read()
n=[0]
def res(m):
    n[0]+=1; k=n[0]; mine,base,th=m[1],m[2],m[3]
    if k==1:
        L=mine.splitlines(1)
        new=[l for l in th.splitlines(1) if re.match(r'\| `(reach|chosen|ranges|typed|aloud|compose)',l)]
        L[0]=L[0].replace('forms; what scripts','forms, finding text; what scripts')
        return L[0]+''.join(new)+''.join(L[1:])
    if k==2:
        out=''
        for l in mine.splitlines(1):
            if l.startswith('| `layout.omg`'): l=l.replace('what is placed by position.','what is placed by position; from the left or from the right.')
            if l.startswith('| `../draw/font.omg`'): l=[x for x in th.splitlines(1) if x.startswith('| `../draw/font.omg`')][0]
            out+=l
        return out
    if k==3: return mine
    if k==4: return mine.replace('`font.omg` can read. Fonts whose outlines are in the CFF format (most\n`.otf` files) are drawn too, with `cff.omg`.','`font.omg` can read for writing from left to right. Fonts whose outlines\nare in the CFF format (most `.otf` files) are drawn too, with `cff.omg`.').replace('There are no ligatures, so fonts that write\na picture','There are no ligatures of Latin letters, so fonts that write\na picture')
    if k==5: return mine+th
    if k==6:
        i=mine.index('- **In the window**'); j=th.index('- **In the window**')
        return mine[:i].replace('no vertical writing;','no vertical writing;')+th[j:]
    raise 1
s=hunks(s).sub(res,s); print(n)
# line counts
def count(m):
    names=re.findall(r'`([\w./-]+)`',m[1])
    fs=[]
    for x in names:
        q='tools/browser/'+x
        q=os.path.normpath(R+q)
        fs.append(q)
    return fs
out=[]
for l in s.split('\n'):
    m=re.match(r'\| (.*?) \| ([\d,]+) \| (.*)$',l)
    if m and ('.omg`' in m[1]) :
        fs=count(m); 
        last='tools/browser'
        tot=0; ok=True; d=None
        for x in re.findall(r'`([\w./-]+)`',m[1]):
            if '/' in x: d=os.path.dirname(x); q=x
            else: q=(d+'/'+x) if d and not os.path.exists(R+'tools/browser/'+x) else x
            q=os.path.normpath(R+'tools/browser/'+q)
            if os.path.exists(q) and q.endswith('.omg'): tot+=sum(1 for _ in open(q,errors='replace'))
            else: ok=False
        if 'five more' in m[1]: ok=False
        if ok:
            r=round(tot,-1); new=f'{r:,}'
            old=int(m[2].replace(',',''))
            if abs(old-tot)>max(20,old*0.03): print(m[1],m[2],'->',new); l=f'| {m[1]} | {new} | {m[3]}'
    out.append(l)
s='\n'.join(out); open(p,'w').write(s)
p=R+'docs/agents/big-programs.md'; s=open(p).read()
def r2(m): return m[1].replace('and `fonts/` with Inter and Liberation. Start with','and `fonts/` with Inter, Liberation, Noto for other scripts\nand signs, and Twemoji. Start with')
s=hunks(s).sub(r2,s); open(p,'w').write(s)
