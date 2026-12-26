f=lambda p:{' '.join(l.replace('/tmp/roms/gbbundle/','').split()[:2]) for l in open(p)}
g=lambda p:{' '.join(l.replace('/tmp/roms/gbbundle/','').split()[:2]):' '.join(l.split()[2:]) for l in open(p)}
a=f('/tmp/w/tn1/base.txt'); b=f('/tmp/w/tn1/fails.txt'); G=g('/tmp/w/tn1/fails.txt'); sb={l.strip() for l in open('/tmp/w/sbpass.txt')}
import itertools
w=sorted(b-a); o=sorted(sb&b); print("WORSE",len(w)); [print(" ",x.split("/")[-1],G[x]) for x in w[:14]]; print("OPEN",len(o)); [print(" ",x.split("/")[-1],G[x]) for x in o if "speedchange" not in x][:14]
