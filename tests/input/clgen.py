import getopt,json,random,sys
r=random.Random(int(sys.argv[2])); W=["--loud","--no-loud","--dry-run","--times","--tag","--times=3","--tag=","--tag=a=b","-l","-t","-g","-lt","-lg3","-t3","-lll","-3","-3l","-g=","-g=x","--","-","a","","-x","--x","--loud=1","-lx","--no-times","--no-times=3","é","-é","-5","-.5","-5x","--no-","-1e5","--ta","a b"]
rows=[[r.choice(W) for _ in range(r.randrange(0,7))] for _ in range(int(sys.argv[3]))]
open(sys.argv[1]+'.in','w').write('\n'.join(json.dumps(x) for x in rows)+'\n')
def isnum(w):
    try: float(w); return True
    except ValueError: return False
out=[]
for ws in rows:
    v={"loud":False,"dry_run":False,"times":None,"tag":[],"rest":[]}
    ok=True; i=0; rest=[]
    ws=list(ws)
    while i<len(ws) and ok:
        w=ws[i]
        if w=='--': rest+=ws[i+1:]; break
        if w in('','-') or not w.startswith('-') or (not w.startswith('--') and w[1]!='3' and w[1:2] in '0123456789.' and isnum(w)): rest.append(w); i+=1; continue
        try:
            # one word at a time, so that words that look like options may be values, as with getopt
            o,left=getopt.getopt(ws[i:i+1] if True else 0,"l3t:g:",["loud","no-loud","dry-run","no-dry-run","times=","tag="])
        except getopt.GetoptError as e:
            if 'requires argument' in str(e) and i+1<len(ws):
                try: o,left=getopt.getopt(ws[i:i+2],"l3t:g:",["loud","no-loud","dry-run","no-dry-run","times=","tag="])
                except getopt.GetoptError: ok=False;break
                i+=1
            else: ok=False;break
        if w.startswith('--') and w.split('=')[0] not in("--loud","--no-loud","--dry-run","--no-dry-run","--times","--tag"): ok=False;break
        for k,x in o:
            if k in('-l','--loud'): v["loud"]=True
            elif k=='--no-loud': v["loud"]=False
            elif k in('-3','--dry-run'): v["dry_run"]=True
            elif k=='--no-dry-run': v["dry_run"]=False
            else:
                if not w.startswith('--') and x.startswith('=') : x=x[1:] if ws[i]==w else x
                if k in('-t','--times'): v["times"]=x
                else: v["tag"].append(x)
        i+=1
    v["rest"]=rest
    out.append(json.dumps(v,ensure_ascii=False,separators=(',',':')) if ok else 'E')
open(sys.argv[1]+'.py','w').write('\n'.join(out)+'\n')
