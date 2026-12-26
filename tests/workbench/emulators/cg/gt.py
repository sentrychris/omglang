import subprocess,shutil
G=0x080000C4
def run(name,o):
    shutil.copy('gyro.gba','gt.gba')
    open('gt.ops','w').write('\n'.join(x[0]+' '+' '.join('%x'%v for v in x[1:]) for x in o)+'\n')
    r=[]
    for p in ('./ref','./our'):
        a=subprocess.run([p,'gt','1735689599000'],capture_output=True,text=True).stdout.split()
        s=''.join('1' if x!='0' else '0' for x in a); r.append(' '.join('%04x'%int(s[i:i+16],2) for i in range(0,len(s)-15,16)))
    print(name,'\n   ref',r[0],'\n   our',r[1])
h=lambda v:('h',G,v); g=('G',G)
init=[('h',G+4,1),('h',G+2,0xB)]
clk=lambda n,m=0:[y for _ in range(n) for y in (h(2|m),h(0|m),g)]
samp=[h(0),h(1),h(0)]
run('three samples m=0',init+(samp+clk(16))*3)
run('three samples m=8',init+([h(8),h(9),h(8)]+clk(16,8))*3)
run('motor changes between',init+samp+clk(16)+[h(8),h(9),h(8)]+clk(16,8)+samp+clk(16))
run('clock high while sampling',init+([h(3),h(1),h(0)]+clk(16))*3)
run('clock high, then both low',init+([h(3),h(2),h(0)]+clk(16))*3)
run('no first zero',init+([h(1),h(0)]+clk(16))*3)
