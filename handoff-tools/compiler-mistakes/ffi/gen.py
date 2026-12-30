#!/usr/bin/env python3
# gen.py SEED DIR: a C library with functions of random signatures (lib.c), an OMG program
# that calls them and is called by them (p.omg), and what it has to print (want.txt).
import random, sys, struct
seed=int(sys.argv[1]); d=sys.argv[2]; R=random.Random(seed)
INT={'i8':(8,1,'int8_t'),'u8':(8,0,'uint8_t'),'i16':(16,1,'int16_t'),'u16':(16,0,'uint16_t'),
     'i32':(32,1,'int32_t'),'u32':(32,0,'uint32_t'),'i64':(64,1,'int64_t'),'u64':(64,0,'uint64_t')}
CT={**{k:v[2] for k,v in INT.items()},'f32':'float','f64':'double','ptr':'void *','str':'const char *','void':'void'}
def rng(t):
    b,s,_=INT[t]; return (-(1<<(b-1)),(1<<(b-1))-1) if s else (0,(1<<b)-1)
def val(t):
    if t in INT:
        lo,hi=rng(t); hi=min(hi,(1<<63)-1)
        return R.choice([lo,hi,0,1,max(lo,-1),R.randint(lo,hi),R.randint(lo,hi)])
    if t=='f64': return R.choice([0.5,-1.25,1e300,3.0,-0.1,R.uniform(-1e6,1e6)])
    if t=='f32': return R.choice([0.5,-1.25,3.0,1024.75,-65536.0,R.randint(-9999,9999)/8])
    if t=='ptr': return R.choice([0,1,4096,(1<<47)-8,R.randint(0,1<<40)])
    if t=='str': return ''.join(R.choice('abcXYZ 019') for _ in range(R.choice([0,1,5,40])))
def omg(t,v):
    if t=='str': return '"'+v+'"'
    if t in('f32','f64'):
        return f'bits_to_float({struct.unpack("<q",struct.pack("<d",v))[0]})' if struct.unpack("<q",struct.pack("<d",v))[0]!=-(1<<63) else '0.0'
    if v==-(1<<63): return '(-9223372036854775807 - 1)'
    return f'({v})' if v<0 else str(v)
def c(t,v):
    if t=='str': return '"'+v+'"'
    if t=='f32': return repr(v)+'f'
    if t=='f64': return repr(v)
    if t=='ptr': return f'(void *){v}LL'
    if t=='u64': return f'{v}ULL'
    if v==-(1<<63): return '(-9223372036854775807LL-1)'
    return f'(({CT[t]}){v}LL)'
def fmt(t): return '%lld' if t in INT and t!='u64' or t=='ptr' else '%llu' if t=='u64' else '%s' if t=='str' else '%lld'
def carg(t,a):
    if t=='u64': return f'(unsigned long long){a}'
    if t=='str': return a
    if t in('f32','f64'): return f'bits((double){a})'
    if t=='ptr': return f'(long long)(intptr_t){a}'
    return f'(long long){a}'
def shown(t,v):
    if t in('f32','f64'): return str(struct.unpack('<q',struct.pack('<d',v))[0])
    return str(v)
def oshow(t,e): return f'float_bits("" + {e})' if t in('f32','f64') else e
kinds=list(INT)+['f32','f64','f32','f64','ptr','str']
C=['#include <stdint.h>','#include <stdio.h>','#include <string.h>','static char last_text[4000];',
   'const char *last(void) { return last_text; }',
   'static long long bits(double d) { long long b; memcpy(&b, &d, 8); return b; }']
O=[';;;omg','alloc lib := ffi_open(args[1])','alloc last := ffi_sym(lib, "last")','proc said() { return ffi_call(last, "str:", []) }']
W=[]
for n in range(24):
    ts=[R.choice(kinds) for _ in range(R.randint(0,6))]; ret=R.choice(kinds+['void'])
    params=', '.join(f'{CT[t]} a{i}' for i,t in enumerate(ts)) or 'void'
    show='snprintf(last_text, 4000, "'+' '.join(fmt(t) for t in ts)+'"'+''.join(', '+carg(t,f'a{i}') for i,t in enumerate(ts))+');'
    rv=val(ret) if ret!='void' else None
    if ret=='u64' and rv is not None and rv>(1<<63)-1: rv=5
    C.append(f'{CT[ret]} f{n}({params}) {{ {show} '+(f'return {c(ret,rv)}; ' if ret!='void' else '')+'}')
    sig=ret+':'+','.join(ts)
    O.append(f'alloc p{n} := ffi_sym(lib, "f{n}")')
    vs=[val(t) for t in ts]
    line=' '.join(shown(t,v) for t,v in zip(ts,vs))
    call=f'ffi_call(p{n}, "{sig}", [{", ".join(omg(t,v) for t,v in zip(ts,vs))}])'
    # in a proc or at the top, once or in a loop
    if R.random()<.4:
        O.append(f'proc g{n}() {{ alloc r := none for i in 0..3 {{ r := {call} }} return r }}'); call=f'g{n}()'
    O.append('emit '+(oshow(ret,call)))
    W.append('' if ret=='void' else shown(ret,rv))
    O.append('emit said()'); W.append(line)
    # called back
    ts=[R.choice(kinds) for _ in range(R.randint(0,6))]; ret=R.choice([k for k in kinds if k!='str']+['void'])
    vs=[val(t) for t in ts]; rv=val(ret) if ret!='void' else None
    fp=f'{CT[ret]} (*cb)('+(', '.join(CT[t] for t in ts) or 'void')+')'
    body=f'cb({", ".join(c(t,v) for t,v in zip(ts,vs))})'
    if ret=='void': C.append(f'void c{n}({fp}) {{ {body}; strcpy(last_text, "void"); }}')
    else: C.append(f'void c{n}({fp}) {{ {CT[ret]} r = {body}; snprintf(last_text, 4000, "{fmt(ret)}", {carg(ret,"r")}); }}')
    names=[f'a{i}' for i in range(len(ts))]
    text='"in" + ' + ' + '.join(f'" " + {oshow(t,a)}' for t,a in zip(ts,names)) if ts else '"in"'
    fn=f'proc({", ".join(names)}) {{ emit {text} '+(f'return {omg(ret,rv)} ' if ret!='void' else '')+'}'
    O+= [f'alloc k{n} := ffi_callback("{ret}:{",".join(ts)}", {fn})', f'ffi_call(ffi_sym(lib, "c{n}"), "void:ptr", [k{n}])','emit said()']
    if R.random()<.5: O.append(f'ffi_callback_free(k{n})')
    W+=['in'+''.join(' '+shown(t,v) for t,v in zip(ts,vs)), 'void' if ret=='void' else shown(ret,rv)]
O.append('ffi_close(lib)')
open(d+'/lib.c','w').write('\n'.join(C)+'\n'); open(d+'/p.omg','w').write('\n'.join(O)+'\n'); open(d+'/want.txt','w').write('\n'.join(W)+'\n')
