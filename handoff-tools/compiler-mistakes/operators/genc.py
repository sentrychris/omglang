import sys; sys.argv=['x','a','b','/tmp/w/ops/dc']
s=open('/tmp/w/ops/ops.py').read().split('def run(')[0]; exec(s)
import itertools
i=0
for op in B:
    for form in ('const','ids','half','half2','known','cond','loop'):
        o=[]
        for a,b in itertools.product(V,V):
            x,y='(%s)'%a if a[0]=='-' else a,'(%s)'%b if b[0]=='-' else b
            if op=='*' and (a[0] in '["' or b[0] in '["') and ('461' in a+b or '1e308' in a+b): continue
            s={'const':'return %s %s %s'%(x,op,y),'ids':'return id(%s) %s id(%s)'%(a,op,b),'half':'return id(%s) %s %s'%(a,op,y),'half2':'return %s %s id(%s)'%(x,op,b),'known':'alloc x := %s\n alloc y := %s\n return x %s y'%(a,b,op),'cond':'if %s %s id(%s) { return 1 }\n return 0'%(x,op,b),'loop':'alloc x := %s\n for i in 0..1 { x := x %s %s }\n return x'%(a,op,y)}[form]
            o.append('proc t%d() { %s }\ntry { say(t%d()) } except e { bad(e) }'%(len(o),s,len(o)))
        open('/tmp/w/ops/dc/p%d.omg'%i,'w').write(H+'\n'.join(o)+'\n'); i+=1
print(i)
