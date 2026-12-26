
import subprocess,sys,time,re,os
img,log=sys.argv[1:3]
if os.path.exists(log): os.unlink(log)
q=subprocess.Popen(['qemu-system-x86_64','-m','128M','-display','none','-vga','std','-snapshot','-cpu','max','-device','intel-hda','-device','hda-output,audiodev=snd0','-audiodev','none,id=snd0','-drive','format=raw,file='+img,'-fw_cfg','name=opt/omgos/cmdline,string=console=serial','-serial','file:'+log,'-monitor','stdio'],stdin=subprocess.PIPE,stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL,text=True)
def text():
    try: return open(log,errors='replace').read().replace('\r','')
    except FileNotFoundError: return ''
def wait(rx,n=1,most=900):
    end=time.time()+most
    while time.time()<end:
        if len(re.findall(rx,text(),re.M))>=n: return True
        time.sleep(.1)
    print('never',rx); return False
names={' ':'spc','.':'dot','/':'slash','-':'minus'}
def typ(s):
    for c in s: q.stdin.write('sendkey '+names.get(c,c)+'\n'); q.stdin.flush(); time.sleep(.03)
    q.stdin.write('sendkey ret\n'); q.stdin.flush()
heaps=0
def mem(what):
    global heaps
    heaps+=1; typ('mem'); wait(r'^\[TERM\] Kernel Heap',heaps)
    t=text(); f=re.findall(r'^\[TERM\] Physical RAM: .*?\(?(\d+) \w+\)?\s*$',t,re.M); h=re.findall(r'^\[TERM\] Kernel Heap: .*$',t,re.M)
    r=re.findall(r'^\[TERM\] Physical RAM: .*$',t,re.M)[-1]
    out.append(what+': '+r[22:]+' | '+h[-1][20:])
out=[]
wait('Console ready')
typ('ustorm 1 2'); wait(r'^\[TERM\] storm over$')
typ('ping 127.0.0.1 1'); wait('1 sent, 1 answered'); time.sleep(1)
mem('before'); 
typ('ustorm 100 40'); wait(r'^\[TERM\] storm over$',2)
typ('ustorm 5000 40 root'); wait(r'^\[TERM\] storm over$',3); time.sleep(1)
mem('after'); time.sleep(4); mem('later')
used=[int(re.search(r'(\d+) / ',o.split('|')[-1]).group(1)) for o in out]
if used[-1]-used[0]>9 or len(sys.argv)>3:
    q.stdin.write('stop\npmemsave 0 0x8000000 "/tmp/os/storm/'+log[:-4]+'.mem"\n'); q.stdin.flush(); time.sleep(6)
q.kill(); print('\n'.join(out))
