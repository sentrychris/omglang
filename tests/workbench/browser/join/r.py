# r.py FILE < answers: "#N m|t|mt|tm" or "#N =" followed by text up to the next line that starts with "#N "
import sys,re
f=sys.argv[1]; T=open(f,encoding='utf-8',errors='surrogateescape').read(); ans={}; cur=None
for l in sys.stdin.read().split('\n'):
    m=re.match(r'^@@(\d+) (m|t|mt|tm|=)$',l)
    if m: cur=int(m[1]); ans[cur]=[m[2],[]]
    elif cur is not None: ans[cur][1].append(l)
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S); n=[0]
def one(m):
    n[0]+=1
    if n[0] not in ans: return m.group(0)
    k,t=ans[n[0]]; a,b,c=m.groups()
    if k=='=':
        while t and t[-1]=='': t.pop()
        return '\n'.join(t)+('\n' if t else '')
    return {'m':a,'t':c,'mt':a+('' if a.endswith('\n\n') or not a.strip() or not c.strip() else '')+c,'tm':c+a}[k]
R=pat.sub(one,T); open(f,'w',encoding='utf-8',errors='surrogateescape').write(R); print(f, 'left', R.count('<<<<<<< MINE'))
