import re,subprocess
p='tools/browser/dom.omg'; X=open(p).read()
th=open('/tmp/w/j3/dom.theirs').read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
i=th.index('proc n_range_fragment'); 
a=th.index('# What an event about the clipboard has in it'); b=th.index('proc for_ranges()'); e=th.index('\n}\n',b)+3
block=th[a:e]
rf=th[i:th.index('\n}\n',i)+3]
n=[0]
def one(m):
    n[0]+=1; k=n[0]; A,B,C=m.groups()
    if k in (1,2): return A+C
    if k==3: return A.replace('alloc NCLASS := 17','alloc NCLASS := 18            # with those of ranges.omg')
    if k==6: return A.replace('    list_pop(parent.kids, i)','    ranges.goes(parent, node, i)\n    list_pop(parent.kids, i)')
    if k==9: return A+'    ranges.all_go(parent)\n'
    if k==28: return '@@BLOCK@@'+A
    if k==35: return A.replace('SHEET_LIST]','SHEET_LIST, ranges.gc_roots()]')
    if k==36: return A.replace('"securitypolicyviolation"]','"securitypolicyviolation",\n                 "selectstart", "selectionchange", "copy", "cut", "paste", "beforeinput"]')
    return A
X=pat.sub(one,X); X=X.replace('@@BLOCK@@',rf+'\n'+block+'\n')
open(p,'w').write(X)
