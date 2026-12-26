# vo.py < cases ("css | body" or "body"): both engines, without and with a doctype
import sys
lines=[l.rstrip('\n') for l in open(0) if l.strip()]
sys.argv=['x','0','0']
src=open('old.py').read(); exec(src.split("if __name__")[0])
def go(doc):
    global HEADS
    HEADS=doc+'<html><head><style>body,table{font-family:"Liberation Mono"}body{font-size:10px;line-height:20px}'
    return pages([(l.split(' | ')[0] if ' | ' in l else '')+'</style></head><body>'+l.split(' | ')[-1].replace('PIC',PIC) for l in lines],9900)
q=go(''); s=go('<!DOCTYPE html>')
for l,a,b in zip(lines,q,s):
    print(l)
    for n,p in (('old',a),('std',b)):
        print('  ',n,'DIFF' if off(p) else 'ok  ',p[0][4:],('\n            '+p[1][4:]) if off(p) else '')
