import random,sys
R=random.Random(int(sys.argv[1])); n=int(sys.argv[2]); DT=sys.argv[3] if len(sys.argv)>3 else '<!DOCTYPE html>'
def st(d):
    s=[]
    if R.random()<.35: s.append('position:'+R.choice(['relative','absolute','fixed','relative']))
    if R.random()<.4: s.append('left:%dpx;top:%dpx'%(R.randint(0,30),R.randint(0,30)))
    if R.random()<.4: s.append('border:%dpx solid'%R.randint(1,6))
    if R.random()<.4: s.append('padding:%dpx'%R.randint(1,9))
    if R.random()<.4: s.append('margin:%dpx'%R.randint(1,9))
    if R.random()<.1: s.append(R.choice(['transform:translate(5px,7px)','will-change:transform','filter:blur(1px)','contain:layout','overflow:hidden']))
    if R.random()<.3: s.append('width:%dpx;height:%dpx'%(R.randint(20,90),R.randint(20,90)))
    return ';'.join(s)
def el(d):
    t=R.choice(['div','div','div','span','table','p','ul'])
    k=''.join(el(d+1) for _ in range(R.randint(0,2))) if d<4 else ''
    if t=='table': return f'<table cellspacing=0 style="{st(d)}"><tr><td style="{st(d)}">{k}</td></tr></table>'
    if t in('p','span'): return f'<{t} style="{st(d)}"><b style="{st(d)}">x</b></{t}>'
    if t=='ul': return f'<ul style="{st(d)}"><li>{k}</li></ul>'
    return f'<div style="{st(d)}">{k}</div>'
print(DT+'<body><style>*{font:20px/20px "Liberation Mono"}</style>')
for i in range(n):
    b=R.choice(['','position:relative;','border:3px solid;','margin:0;','position:relative;border:2px solid;padding:3px;'])
    print(f'<template data-b="{b}">{el(0)}{el(0)}</template>')
print('''<script>
const T=[...document.querySelectorAll('template')];let i=0
for(const t of T){document.body.setAttribute('style',t.getAttribute('data-b'));const h=document.createElement('main');h.innerHTML=t.innerHTML;document.body.appendChild(h)
 let k=0;for(const e of [document.body,...h.querySelectorAll('*')]){console.log(i,k++,e.tagName,e.offsetTop,e.offsetLeft,(e.offsetParent||{}).tagName,e.clientTop,e.clientLeft)}
 h.remove();i++}
</script>''')
