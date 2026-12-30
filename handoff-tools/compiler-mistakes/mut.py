#!/usr/bin/env python3
# Change real programs a little and run them every way. mut.py SEED SECONDS WAYS
import random,re,subprocess,sys,os,time,resource,signal,glob,shutil
seed=int(sys.argv[1]); secs=float(sys.argv[2]); ways=sys.argv[3].split(',')
os.environ['ASAN_OPTIONS']='detect_leaks=0'
TC=os.environ.get('TC','/tmp/tc1'); CK=os.environ.get('CK','/tmp/checked1')
REPO='/home/user/omglang/'
D=f'/tmp/w/mut{seed}'; shutil.rmtree(D,ignore_errors=True); os.makedirs(D+'/keep'); os.makedirs(D+'/cwd')
BAD=re.compile(r'\b(file_\w+|read_file|read_dir|remove\w*|make_\w*(dir|link|fifo)|subprocess|process_\w+|chmod|time_\w+|clock_\w+|random_bytes|fork|pty_\w+|tcp_\w+|udp_\w+|dns_\w+|window_\w+|audio_\w+|exit\w*|getpid|ffi_\w+|sleep_ms|open_dir|std/(files|process|workers|ffi|time)|stdin\w*|shared_\w+|umask|disk\w*|terminal\w*|signal\w*|user_ids|env_get|clipboard\w*|executable_path|module_file|current_dir|args|native_image|__\w*(peek|poke)\w*|error_trail\w*|_omg_\w+)\b')
srcs=[]
for g in ('tests/conformance/*.omg','tests/conformance/fail/*.omg','examples/*.omg','benchmarks/programs/*.omg','std/*.omg','tests/regression/*.omg','tests/types/*.omg'):
    for f in glob.glob(REPO+g):
        s=open(f,encoding='utf8',errors='surrogateescape').read()
        if '_memory' not in f and 'far_angles' not in f and 'math_digits' not in f and not BAD.search(s) and len(s)<60000: srcs.append((f,s))
R=random.Random(seed)
print(len(srcs),'programs',flush=True)
TOK=re.compile(r'#[^\n]*|/\*.*?\*/|f?"(?:\\.|[^"\\])*"|\d[\w.]*|[A-Za-z_]\w*|\*\*|//=?|<<=?|>>=?|\|>|\?\?|\.\.=?|[<>=!:+\-*/%&|^]=|\s+|.',re.S)
KW=set('alloc emit if elif else loop for in break continue proc return match case try except finally class extends super self static is facts import as not and or true false none'.split())
OPS=[['+','-','*','//','%','&','|','^','<<','>>','/','**'],['==','!=','<','<=','>','>=','is','in'],['and','or','??'],['+=','-=','*=','//=','%=','&=','|=','^=','<<=','>>=',':=','/='],['..','..='],['break','continue'],['true','false','none']]
NUM=['0','1','2','-1','3','7','8','255','256','65536','4294967296','9223372036854775807','(-9223372036854775807 - 1)','0.5','2.0','1e300','63','64','"a"','none','true','[]','{}']
def mutate(s,r):
    t=TOK.findall(s)
    real=[i for i,x in enumerate(t) if not x.isspace() and x[0]!='#' and not x.startswith('/*')]
    if not real: return s
    ids=[t[i] for i in real if re.match(r'[A-Za-z_]\w*$',t[i]) and t[i] not in KW]
    for _ in range(r.choice([1,1,2,2,3,5])):
        for _ in range(30):
            i=r.choice(real); x=t[i]; k=r.random()
            if x[0].isdigit(): t[i]=r.choice(NUM) if k<.6 else str(r.randrange(20)); break
            g=[o for o in OPS if x in o]
            if g: t[i]=r.choice(g[0]); break
            if re.match(r'[A-Za-z_]\w*$',x) and x not in KW and k<.5: t[i]=r.choice(ids); break
            if x[0]=='"' and k<.4: t[i]=r.choice(['""','"a"','5','"é"','"\\0"','none']); break
            if k>.93:   # a line twice, or away
                l=''.join(t).split('\n'); j=r.randrange(len(l))
                if r.random()<.5: l.insert(j,l[r.randrange(len(l))])
                else: del l[j]
                t=TOK.findall('\n'.join(l)); real=[i for i,x in enumerate(t) if not x.isspace() and x[0]!='#']
                if not real: return s
                break
    return ''.join(t)
def lim():
    resource.setrlimit(resource.RLIMIT_AS,(6<<30,6<<30)) if 'san' not in ways else None; os.setsid()
def run(cmd,to=6):
    p=subprocess.Popen(cmd,stdout=open(D+'/out','wb'),stderr=open(D+'/err','wb'),stdin=subprocess.DEVNULL,cwd=D+'/cwd',preexec_fn=lim)
    try: rc=p.wait(to)
    except subprocess.TimeoutExpired:
        os.killpg(p.pid,signal.SIGKILL); p.wait(); return 'timeout',b'',''
    out=open(D+'/out','rb').read(2000000); err=open(D+'/err','rb').read()[-3000:].decode('utf8','replace').strip().split('\n')[-1]
    return rc,out,err
def one(way,f):
    if way=='vm': return run([TC+'/omg','--vm',f])
    if way in('x64','mem','arm'):
        b=D+'/b_'+way; T=CK if way=='mem' else TC
        r=run([T+'/omg','--build',f,b]+(['--target','linux-arm64'] if way=='arm' else []),30)
        if r[0]!=0: return ('BUILD',)+r[1:]
        return run([b] if way!='arm' else ['qemu-aarch64','-s','70000000','-L','/usr/aarch64-linux-gnu',b],20 if way!='x64' else 6)
    if way=='js':
        r=run([TC+'/omg','--emit-js',f,D+'/j.js'],30)
        if r[0]!=0: return ('BUILD',)+r[1:]
        return run(['node',D+'/j.js'],10)
    cc=['gcc','-O1'] if way=='c' else ['gcc','-O0','-g1','-DOMG_SEARCH_EVERY=50','-fsanitize=address,undefined','-fno-sanitize-recover=all'] if way=='san' else ['clang','-O2']
    r=run([TC+'/omg','--emit-c',f,D+'/c.c'],30)
    if r[0]!=0: return ('BUILD',)+r[1:]
    r=run(cc+['-w','-I',TC,D+'/c.c','-o',D+'/c.x','-lm','-ldl'],100)
    if r[0]!=0: return ('CC',)+r[1:]
    return run([D+'/c.x'],20)
NUMS=re.compile(rb'-?\d+\.\d{12,}(e[-+]\d+)?')
def near(b): return NUMS.sub(lambda m: b'%.13g'%float(m.group(0)),b)
t0=time.time(); n=ran=bad=0; kinds={}
while time.time()-t0<secs:
    n+=1; r=random.Random(seed*1000003+n); f0,s=r.choice(srcs); m=mutate(s,r)
    # its imports are found beside the original
    p=os.path.dirname(f0)+'/zz_mut_%d.omg'%seed
    if 'import "' in m:
        m=re.sub(r'import "(?!std/)([^"]*)"',lambda k:'import "'+os.path.normpath(os.path.join(os.path.dirname(f0),k.group(1)))+'"',m)
    if os.environ.get('WRAP'):
        # all but the imports in a proc that is called in a `try`, three times
        ls=m.split('\n'); im=[l for l in ls if re.match(r'\s*(import\s|;;;omg)',l)]; ot=[l for l in ls if l not in im]
        m='\n'.join(im)+'\nproc zz_all(zz_n) {\n'+'\n'.join(ot)+'\n}\nfor zz in 0..3 { try { zz_all([zz]) } except zz_e { emit zz_e[0:str_find(zz_e + ":", ":")] } }\n'
    p=D+'/p.omg'; open(p,'w',encoding='utf8',errors='surrogateescape').write(m)
    c=run([TC+'/omg','--compile',p,D+'/p.omgb'],20)
    if c[0]!=0:
        if c[0]=='timeout' or (isinstance(c[0],int) and c[0]<0) or not any(w in open(D+'/err',errors='replace').read() for w in ('SyntaxError','ModuleImportError')):
            k=D+f'/keep/{n}.omg'; shutil.copy(p,k); print('COMPILE',k,os.path.basename(f0),c[0],c[2][:200],flush=True); bad+=1
        continue
    a=one('vm',p)
    if a[0]=='timeout' or 'recursion' in a[2] or 'emory' in a[2]: continue
    ran+=1; ka=a[2].split(':')[0]
    for w in ways:
        b=one(w,p)
        if b[0]=='timeout' and w in('js','san','mem','arm'): continue
        kb=b[2].split(':')[0]
        if w=='js': b=(b[0],near(b[1]),b[2]); a2=a; a=(a[0],near(a[1]),a[2])
        if w=='san' and 'ERROR' not in b[2] and 'SUMMARY' not in b[2] and False: continue
        if b[0]!=a[0] or b[1]!=a[1] or (a[0]!=0 and ka!=kb):
            if 'recursion' in b[2]: continue
            k=D+f'/keep/{n}.omg'; shutil.copy(p,k); bad+=1
            i=next((i for i,(x,y) in enumerate(zip(a[1].split(b'\n'),b[1].split(b'\n'))) if x!=y),-1)
            la=a[1].split(b'\n'); lb=b[1].split(b'\n')
            print('DIFF',w,k,os.path.basename(f0),a[0],b[0],'|',ka[:60],'|',b[2][:160],'| line',i,la[i][:90] if i>=0 else len(la),lb[i][:90] if i>=0 else len(lb),flush=True)
print(f'{n} made, {ran} ran, {bad} bad')
