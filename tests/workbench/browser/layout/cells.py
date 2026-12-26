import json
from PIL import Image,ImageChops
D='/tmp/w/geo/mk/'; cells=json.load(open(D+'cells.json')); good=[]; bad=0
for k in range(5):
    c,n,o=[Image.open(D+x+str(k)+'.png').convert('RGB') for x in 'cno']
    for i in range(48):
        x,y=(i%6)*133,(i//6)*103; box=(x,y,x+133,y+103); a=c.crop(box)
        diff=lambda q:ImageChops.difference(a,q.crop(box)).convert('L').point(lambda v:255 if v>12 else 0).histogram()[255]
        d=diff(o); bad+=d>0
        cols=len(a.getcolors(5000)); 
        if d==0 and diff(n)>150 and cols>=5: good.append((cols+diff(n)/1500, k*48+i))
        g=lambda q:q.crop(box).resize((33,26),Image.BOX)
        z=ImageChops.difference(g(c),g(o)).convert('L').point(lambda v:255 if v>45 else 0).histogram()[255]
        if z: print(k,i,d,z)
good.sort(reverse=True); json.dump([cells[i] for _,i in good],open(D+'good.json','w')); print(len(good),'good',bad,'differ')
