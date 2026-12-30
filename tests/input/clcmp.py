import json
a=open('/tmp/w/b/c2.py').read().split('\n')[:-1];b=open('/tmp/w/b/c2.omg').read().split('\n')[:-1];i=open('/tmp/w/b/c2.in').read().split('\n')
n=0;e=0
for x,y,z in zip(a,b,i):
    if x=='E': e+=1
    if (x=='E')!=(y=='E') or x!='E' and json.loads(x)!=json.loads(y):
        n+=1
        if n<8: print(z,'\n py',x,'\n omg',y)
print(len(a),len(b),'differ',n,'errors',e)
