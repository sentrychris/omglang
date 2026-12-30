import json,sys,collections
A=open(sys.argv[1]+'.exp').read().split('\n')[:-1];B=open(sys.argv[2]).read().split('\n')[:-1];I=open(sys.argv[1]+'.in').read().split('\n')
print(len(A),len(B)); kinds=collections.defaultdict(list); ok=0
for a,b,i in zip(A,B,I):
    ea,eb=a[:2]=='E ',b[:2]=='E '
    ok+=not ea
    if ea and eb: continue
    if ea or eb: k=('expat refuses: '+a.split(':')[0] if ea else 'omg refuses: '+b.split(': ')[-1][:60])
    elif json.loads(a)!=json.loads(b): k='tree'
    else: continue
    kinds[k].append((i,a,b))
print('accepted',ok)
for k,v in sorted(kinds.items(),key=lambda x:-len(x[1])):
    m=min(v,key=lambda x:len(x[0])); print(len(v),k,'\n   ',m[0][:200],'\n   ',m[1][:150],'\n   ',m[2][:150])
