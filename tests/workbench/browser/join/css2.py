import re
p='tools/browser/css.omg'; T=open(p).read()
i=T.index('<<<<<<< MINE\n'); pat=re.compile(r'<<<<<<< MINE\n(.*?)\|\|\|\|\|\|\| BASE\n(.*?)=======\n(.*?)>>>>>>> THEIRS\n',re.S)
ms=list(pat.finditer(T))
a1,b1,c1=ms[0].groups(); a2,b2,c2=ms[1].groups()
head=a1[:a1.index('# Put the declarations of the matched')]
sec1=a2[:a2.index('    # 2. the declarations')]
new=head+c1+'    alloc sp := {}\n    sideways := false\n'
rest=T[ms[1].end():ms[2].start()]
k=rest.index('proc cascade(matched, extra, hints, ps, depth) {\n')
k2=rest.index('    # 2. the declarations. Which side')
rest=rest[:k]+'proc cascade(matched, extra, hints, ps, depth, tag) {\n'+sec1+rest[k2:]
a3=ms[2].groups()[0]
T=T[:ms[0].start()]+new+rest+a3+T[ms[2].end():]
T=T.replace('alloc OLD_SHEET := "table { text-align: left;','alloc OLD_SHEET := "table { text-align: start;')
open(p,'w').write(T)
