import random,sys
R=random.Random(int(sys.argv[1])); n=int(sys.argv[2]); X=sys.argv[3] if len(sys.argv)>3 else ''
def edge():
    s=[]
    if R.random()<.6: s.append(R.choice(['padding:0 7px','padding-left:7px','padding-right:7px','margin:0 5px','margin-right:5px','margin-left:5px','margin-left:-3px','margin-right:-3px','border:2px solid']))
    if 'n' in X and R.random()<.15: s.append(R.choice(['white-space:nowrap','white-space:normal','white-space:pre-wrap']))
    return f' style="{";".join(s)}"' if s else ''
def run(d,k):
    o=''
    for _ in range(R.randint(1,k)):
        r=R.random()
        if r<.42: o+=R.choice(['a','bb','ccc','dddd'])
        elif r<.72: o+=' '
        elif r<.92 and d<3: o+=f'<u{edge()}>{run(d+1,4) if R.random()<.85 else ""}</u>'
        elif r<.97 and 'a' in X: o+='<s style="display:inline-block;width:%dpx;height:3px"></s>'%R.choice([0,9,13])
        elif 'b' in X: o+='<br>'
        elif 'f' in X: o+='<i style="float:left;width:4px;height:4px"></i>'
    return o
for i in range(n):
    w=R.choice(['min-content','max-content','%dpx'%R.randint(5,90),'%dpx'%R.randint(5,90),'%dpx'%R.randint(5,90)])
    print(f'<div style="width:{w};font-family:Liberation Mono">{run(0,7)}</div>')
