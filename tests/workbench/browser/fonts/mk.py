# mk.py FOLDER: fonts whose letters say by their width which font they are from
import sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
def box(w,h,b=0):
    p=TTGlyphPen(None); p.moveTo((50,b)); p.lineTo((50,h)); p.lineTo((w-50,h)); p.lineTo((w-50,b)); p.closePath(); return p.glyph()
def make(path,name,w,cps,asc=800,desc=-200,gap=0,style='Regular',weight=400,axes=None):
    fb=FontBuilder(1000,isTTF=True)
    fb.setupGlyphOrder(['.notdef','space','a'])
    fb.setupCharacterMap({c:('space' if c in (32,160) else 'a') for c in cps})
    e=TTGlyphPen(None).glyph()
    fb.setupGlyf({'.notdef':box(w,700),'space':e,'a':box(w,600)})
    fb.setupHorizontalMetrics({'.notdef':(w,50),'space':(w,0),'a':(w,50)})
    fb.setupHorizontalHeader(ascent=asc,descent=desc,lineGap=gap)
    fb.setupNameTable({'familyName':name,'styleName':style,'uniqueFontIdentifier':name+style,'fullName':name+' '+style,'psName':name+'-'+style,'version':'1.0'})
    fb.setupOS2(sTypoAscender=asc,sTypoDescender=desc,sTypoLineGap=gap,usWinAscent=max(asc,0),usWinDescent=max(-desc,0),usWeightClass=weight,sxHeight=600,sCapHeight=700)
    fb.setupPost()
    if axes:
        fb.setupFvar([(t,lo,d,hi,t) for t,lo,d,hi,dw in axes],[])
        from fontTools.ttLib.tables.TupleVariation import TupleVariation
        var={g:[TupleVariation({t:(0,1,1)},[(0,0)]*n+[(0,0),(dw,0),(0,0),(0,0)]) for t,lo,d,hi,dw in axes] for g,n in (('.notdef',4),('space',0),('a',4))}
        fb.setupGvar(var)
    fb.save(path)
L=list(range(32,127))+list(range(0xA0,0x180))
G=[32]+list(range(0x370,0x400)); C=list(range(0x400,0x460))
if __name__=='__main__':
    d=sys.argv[1]
    for w in range(4,16):
        make(f'{d}/w{w}.ttf',f'W{w}',w*100,L)
    make(f'{d}/greek.ttf','Greek',1700,G); make(f'{d}/cyr.ttf','Cyr',1800,C)
    make(f'{d}/tall.ttf','Tall',1000,L,asc=1500,desc=-500,gap=300)
    make(f'{d}/var.ttf','Var',500,L,axes=[('wght',100,400,900,500),('wdth',50,100,200,1000)])
