import sys,json
from PIL import Image
D='/tmp/w/geo/mk/'; cells=json.load(open(D+'cells.json')); l=[a.split(',') for a in sys.argv[1:]]
im=Image.new('RGB',(len(l)*140*2,103*2*2+10),'red')
for q,(k,i) in enumerate(l):
    k,i=int(k),int(i); x,y=(i%6)*133,(i//6)*103; print(k,i,cells[k*48+i])
    for r,z in enumerate('co'): im.paste(Image.open(D+z+str(k)+'.png').convert('RGB').crop((x,y,x+133,y+103)).resize((266,206)),(q*280,r*212))
im.save('/tmp/w/geo/pic.png')
