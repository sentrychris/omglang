# hunks.py WORKTREE BASE [FILE...]: each changed hunk becomes a fixup of the newest commit (since BASE) that wrote the lines it takes away
import re,subprocess,sys
w,base,*files=sys.argv[1:]
def git(*a,inp=None):
    r=subprocess.run(['git','-C',w,*a],capture_output=True,text=True,input=inp)
    if r.returncode: print(a,r.stdout,r.stderr); sys.exit(1)
    return r.stdout
order={h:i for i,h in enumerate(git('rev-list','--reverse',f'{base}..HEAD').split())}
files=files or git('diff','--name-only').split()
for f in files:
    d=git('diff','-U0','--',f); parts=re.split(r'(?m)^(?=@@ )',d); head,hs=parts[0],parts[1:]
    by={}
    for h in hs:
        a,n=re.match(r'@@ -(\d+)(?:,(\d+))? ',h).groups(); a=int(a); n=1 if n is None else int(n)
        if n==0: n=1                      # what is only new belongs to the line above it
        cs={l.split()[0].lstrip('^') for l in git('blame','-s','-l','-L',f'{a},+{n}','HEAD','--',f).splitlines()}
        cs=[c for c in cs if c in order]
        if not cs: print(f,a,'is older than the base'); sys.exit(1)
        by.setdefault(max(cs,key=order.get),[]).append(h)
    for c,hh in by.items():
        # places are those of the state before all hunks: from below, one after the other
        idx=[]
        for h in hh: idx.append(h)
        shift=0
        git('apply','--cached','--unidiff-zero','--recount','-',inp=head+''.join(idx)) if len(by)==1 else [git('apply','--cached','--unidiff-zero','--recount','-',inp=head+h) for h in reversed(idx)]
        git('commit','-q',f'--fixup={c}'); print(f,len(hh),c[:10],git('log','-1','--format=%s',c).strip())
