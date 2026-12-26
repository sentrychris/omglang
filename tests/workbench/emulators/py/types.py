import re,sys
c=open(sys.argv[1],errors='replace').read()
core='/home/user/omglang/tools/gb/%s'
for f in ('gba_core.omg','core.omg'):
    s=open(core%f).read()
    names=re.findall(r'^alloc (\w+) := (?:-?\d+|0x[0-9A-F]+|true|false|INF_CYC)\s*(?:#.*)?$',s,re.M)
    bad=[n for n in names if re.search(r'^static Value v___mod_\d__%s '%n,c,re.M)]
    mark=re.findall(r'^static Value v___mod_\d__(cpu_cyc|reg_pc|total_cycles) ',c,re.M)
    if bad: print('UNTYPED in',f,':',' '.join(bad))
