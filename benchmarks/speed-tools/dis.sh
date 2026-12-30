# dis.sh BIN PROC: its machine code without addresses
python3 - "$1" "$2" <<'PY'
import subprocess,sys,re
p,n=sys.argv[1:]
o=subprocess.run(['nm','-n',p],capture_output=True,text=True).stdout.split('\n')
r=[(int(l.split()[0],16),l.split()[2]) for l in o if len(l.split())==3]
for (a,m),(b,_) in zip(r,r[1:]):
    if m==n:
        t=subprocess.run(['objdump','-d','-M','intel','--no-show-raw-insn',f'--start-address={a}',f'--stop-address={b}',p],capture_output=True,text=True).stdout.split('\n')
        for l in t[7:]:
            l=re.sub(r'^\s*[0-9a-f]+:\t','',l); l=re.sub(r'\[rip.*','[rip]',l); l=re.sub(r'\b(j\w+)\s+[0-9a-f]+ <.*?\+0x([0-9a-f]+)>',r'\1 L',l); l=re.sub(r'(call)\s+[0-9a-f]+ <(.*)>',r'\1 \2',l); print(l)
PY
