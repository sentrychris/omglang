P='/home/user/omglang/tools/gb/gba_core.omg'; s=open(P).read()
i=s.index("# Runs until `cpu_cyc` reaches run_limit()."); j=s.index("# === Event-Driven Scheduler")
open(P,'w').write(s[:i]+open('/tmp/w/newcpu.omg').read()+"\n"+s[j:])
