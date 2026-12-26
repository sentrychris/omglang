# the words in which the lines of two consoles differ
import difflib,sys
a=[l for l in open('/tmp/w/idl/qa.txt') if not l.startswith('The specified')];b=[l for l in open('/tmp/w/idl/qb.txt') if not l.startswith('The specified')]
n=0
for x,y in zip(a,b):
    if x!=y:
        X=x.strip().split('&"');Y=y.strip().split('&"')
        print(x.split('"')[0], [w for w in difflib.ndiff(X,Y) if w[0]!=' ' and w[0]!='?'][:6]); n+=1
        if n>int(sys.argv[1]): break
print(len(a),len(b))
