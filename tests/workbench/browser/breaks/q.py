import json,subprocess,sys,os
def ask(qs):
    open('/tmp/w/brk/t.txt','w').write('\n'.join(json.dumps(q) for q in qs)+'\n')
    e=dict(os.environ); e['NODE_PATH']=subprocess.check_output(['npm','root','-g'],text=True).strip()
    subprocess.check_call(['node','/tmp/w/brk/ask.js','/tmp/w/brk/t.txt','/tmp/w/brk/t.out'],env=e)
    return [json.loads(l) for l in open('/tmp/w/brk/t.out')]
def show(qs):
    for q,b in zip(qs,ask(qs)):
        t=q[0]; o=''
        for i,c in enumerate(t): o+=('|' if i in b else '')+c
        print(repr(o),*q[1:])
