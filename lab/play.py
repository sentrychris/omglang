import os,random,subprocess,sys
seed,rounds,d=int(sys.argv[1]),int(sys.argv[2]),sys.argv[3]; r=random.Random(seed); os.chdir(d)
dirs=["."]; files=[]
def name(): return r.choice(["f","a longer name ","größe 漢字 ","x"*r.choice([1,30,200])])+str(r.randrange(10**6))
for i in range(rounds):
    op=r.random()
    try:
        if op<.35 or not files:
            p=r.choice(dirs)+"/"+name(); f=open(p,"wb"); f.write(os.urandom(100)*r.choice([0,1,50,700,3000])); f.close(); files.append(p)
        elif op<.42: p=r.choice(dirs)+"/"+name(); os.mkdir(p); dirs.append(p)
        elif op<.52: p=files.pop(r.randrange(len(files))); os.unlink(p)
        elif op<.62:
            k=r.randrange(len(files)); q=r.choice(dirs)+"/"+name(); os.rename(files[k],q); files[k]=q
        elif op<.76:
            p=r.choice(files); f=open(p,"r+b")
            for j in range(r.choice([1,3,40])): f.seek(r.randrange(0,1000000)); f.write(b"y"*r.choice([100,4096,9000]))
            f.close()
        elif op<.82: os.truncate(r.choice(files),r.choice([0,10,5000,100000]))
        elif op<.85: os.symlink("t"*r.choice([5,300,1000]),r.choice(dirs)+"/"+name())
        elif op<.89: p=r.choice(files); q=r.choice(dirs)+"/"+name(); os.link(p,q); files.append(q)
        elif op<.95: q=r.choice(dirs)+"/"+name(); subprocess.run(["cp","-c",r.choice(files),q]); files.append(q)
        elif op<.97: os.chmod(r.choice(files),r.randrange(0o1000)|0o600)
        elif op<.98: subprocess.run(["xattr","-w","test","x"*r.choice([5,3000]),r.choice(files)])
        else:
            base=r.choice(dirs)+"/"+name(); os.mkdir(base); dirs.append(base)
            for j in range(r.choice([20,150])): p=base+"/"+name(); open(p,"w").close(); files.append(p)
    except FileNotFoundError: pass
    except OSError as e:
        if e.errno not in (17,28,62,63,1,13): raise
