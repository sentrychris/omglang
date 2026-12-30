import re,subprocess,random,sys,os
from concurrent.futures import ThreadPoolExecutor
src=open('/tmp/w3/src/backends/native-c.omg',encoding='utf-8').read()
B={}
for n,a in re.findall(r'if name == "(\w+)"\s+and argc == (\d) \{ return',src): B.setdefault(n,set()).add(int(a))
skip=set('exit exit_with_error process_exec fork sleep_ms stdin_readline stdin_read stdin_read_bytes stdin_read_key time_set clock_adjust process_kill process_stop process_signal process_group terminal_group terminal_settings stdin_set_raw print umask process_confine process_limit process_nice signal_action disk_sync ffi_close ffi_sym tcp_accept tcp_poll udp_recv udp_open tcp_connect tcp_listen udp_send time_ms ffi_free ffi_write ffi_read ffi_call chroot shared_remove file_set_owner'.split())
pool=['0','1','-1','99','1.5','""','"nofile"','"a" + chr(0) + "b"','[1, 2]','["x"]','[300]','to_bytes([1, 2])','{}','{a: 1}','none','true','pr','[[1], {b: 2}]','"/tmp"','"["','"r"','"-"','"127.0.0.1"']
def run(k):
    n,ar=k; rnd=random.Random(n+str(ar))
    combos=[[p] for p in pool] if ar==1 else [[rnd.choice(pool) for _ in range(ar)] for _ in range(120)]
    if ar==0: combos=[[]]
    if ar==2: combos=[[a,b] for a in pool for b in pool]
    src=';;;omg\nproc pr(a) { return a }\nalloc v := none\nproc f(k) {\n'
    src+=''.join(f'    if k == {i} {{ return {n}({", ".join(c)}) }}\n' for i,c in enumerate(combos))
    src+='}\nalloc hs := 0\nfor r in 0..int(args[-1]) { for k in 0..%d { try { v := f(k) } except e { v := e  hs += 1 } } }\nemit "raised " + hs\n'%len(combos)
    b=f'/tmp/w/lk/bi/{n}_{ar}'; open(b+'.omg','w').write(src)
    a=subprocess.run(['/tmp/tc6/omg','--emit-c',b+'.omg',b+'.c'],capture_output=True,text=True)
    if a.returncode: return k,'compile '+(a.stdout+a.stderr)[:150]
    a=subprocess.run(['cc','-O0','-w','-o',b,b+'.c','-lm','-ldl'],capture_output=True,text=True)
    d=f'/tmp/w/lk/bi/d_{n}_{ar}'; os.makedirs(d,exist_ok=True); r=[]
    for reps in (40,80):
        try: x=subprocess.run(['timeout','50',b,str(reps)],cwd=d,capture_output=True,text=True,errors='replace',stdin=subprocess.DEVNULL,env={**os.environ,'LD_PRELOAD':'/tmp/w/lk/mi2.so'})
        except Exception as e: return k,str(e)
        m=re.search(r'in use (\d+) bytes',x.stderr); h=re.search(r'raised (\d+)',x.stdout)
        r.append((int(m.group(1)) if m else -1,x.returncode,h and int(h.group(1)),x.stderr[-150:] if not m else ''))
    os.remove(b); os.remove(b+'.c'); return k,(r[1][0]-r[0][0],r)
ks=[(n,a) for n in sorted(B) for a in sorted(B[n]) if n not in skip]
if len(sys.argv)>1: ks=[k for k in ks if k[0] in sys.argv[1:]]
with ThreadPoolExecutor(4) as ex:
    for k,r in ex.map(run,ks):
        if isinstance(r,str) or abs(r[0])>300 or r[1][0][1] or r[1][1][1]: print(k,r,flush=True)
print('done',len(ks))
