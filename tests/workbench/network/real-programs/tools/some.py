# some.py WORKTREE 'work;work' 'report;report' REPORT_FROM REPORT_TO : a copy of os-net.sh with only these machines
import sys,re
w,work,rep=sys.argv[1:4]
L=open(w+"/tests/os-net.sh").read().split("\n")
b=L.index("osn_begin")
head=[l for l in L[:b] if not l.startswith("osn_later ")]
out=head+["osn_later "+x for x in work.split(";")]+["osn_begin","wait $osn_jobs"]
if "osn_alone" in work:
    i=next(k for k,l in enumerate(L) if l=='section "OMG-OS: a machine without a network"')
    j=next(k for k,l in enumerate(L) if k>i+1 and l.startswith("section "))
    out+=L[i:j]
out+=["osn_report "+x for x in rep.split(";") if x]
tail=[l for l in L if l.strip() in ("finish","summary","print_summary")]
out+=["fi"]
open(w+"/tests/some_os_net.sh","w").write("\n".join(out)+"\n")
print(tail)
