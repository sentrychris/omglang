import sys,re
# breaks the lines of a page's script at statements of its top level
def tidy(js):
    out=[];cur='';d=0;q=None;i=0
    while i<len(js):
        c=js[i]
        if q:
            cur+=c
            if c=='\\': cur+=js[i+1]; i+=1
            elif c==q: q=None
        elif js.startswith('//',i) and d==0:
            e=js.index('\n',i); out.append(js[i:e]); i=e+1; cur=''; continue
        elif c in '\'"`': q=c; cur+=c
        elif c in '([{': d+=1; cur+=c
        elif c in ')]}': d-=1; cur+=c
        elif c==';' and d==0: out.append((cur+c).strip()); cur=''
        elif c=='\n': 
            if cur.strip(): 
                if d==0: out.append(cur.strip()); cur=''
                else: cur=cur.rstrip()+'\n'
        else: cur+=c
        i+=1
    if cur.strip(): out.append(cur.strip())
    # short ones share a line
    r=[]
    for l in out:
        if r and not l.startswith('//') and not r[-1].startswith('//') and len(r[-1])+len(l)<110 and '\n' not in l+r[-1] and not l.startswith(('t(','T(','see(')): r[-1]+=' '+l
        else: r.append(l)
    return '\n'.join(r)
def write(name,note,head,js):
    js=tidy(js)
    js=js.replace('f.toString().slice(4)','String(f).replace(/^\\(\\)\\s*=>\\s*/,"")').replace("'=>',r)","'=>',String(r))")
    js=re.sub(r'\bt\(\(\)=>','t(() => ',js); js=re.sub(r'\) => \(\)','',js)
    open('/tmp/w/psl/tests/browser/pages/js/'+name+'.html','w').write('<!DOCTYPE html><meta charset=utf-8>\n<!-- '+note+' -->\n'+head.strip()+'\n<script>\n'+js+'\n</script>\n')
