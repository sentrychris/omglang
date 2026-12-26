# ptcp.py WORKTREE TEST...: a copy of peer_tcp.omg that only runs these tests
import sys,re
s=open(sys.argv[1]+'/tests/os-net/peer_tcp.omg').read()
i=s.index('        if test_open() {'); j=s.index('    } else {\n        check("takes an address"')
s=s[:i]+''.join('        %s()\n'%t for t in sys.argv[2:])+s[j:]
open(sys.argv[1]+'/tests/os-net/peer_part.omg','w').write(s)
