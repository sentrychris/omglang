import sys,capstone
# dis.py ROM ADDR LEN [arm]
d=open(sys.argv[1],'rb').read(); a=int(sys.argv[2],16); n=int(sys.argv[3]); arm=len(sys.argv)>4
base=int(sys.argv[5],16) if len(sys.argv)>5 else 0x08000000
m=capstone.Cs(capstone.CS_ARCH_ARM,capstone.CS_MODE_ARM if arm else capstone.CS_MODE_THUMB); m.skipdata=True
for i in m.disasm(d[a-base:a-base+n],a): print("%x: %-10s %s %s"%(i.address,i.bytes.hex(),i.mnemonic,i.op_str))
