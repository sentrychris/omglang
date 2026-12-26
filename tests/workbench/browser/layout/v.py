# cells from stdin, one per line: shows both engines' numbers
import sys,os
sys.argv=['x','0','0']
src=open('cut.py').read().replace('\nmain()\n','\n')
exec(src)
gen=open('p/1.html').read().split('\n')
HEADS=gen[0]+'\n'; T=[l for l in gen if l.startswith('<script>')][0]
import fileinput
cells=[l.rstrip('\n') for l in open(0) if l.strip()]
bad,A,O=run(HEADS,T,cells,'v')
for c,x,y,b in zip(cells,A,O,bad):
    print('DIFF' if b else 'ok  ',c); X=' '.join(x.split()[2:]);Y=' '.join(y.split()[2:])
    print('       chromium',X); 
    if b: print('       ours    ',Y)
