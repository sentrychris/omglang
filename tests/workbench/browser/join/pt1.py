import re
p='tools/browser/paint.omg'; X=open(p).read()
pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
n=[0]
def one(m):
    n[0]+=1; k=n[0]; A,B,C=m.groups()
    if k==1: return A+C.replace('[12, x','[26, x')
    if k==2: return A+C
    if k==11: return A+C
    return A
X=pat.sub(one,X)
open(p,'w').write(X)
