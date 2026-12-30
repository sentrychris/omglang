# reduces the lines `case N {...}` that change() needs
import subprocess,re,sys
src=open(sys.argv[1]).read()
def differs(t):
    open('/tmp/w/ifc/red.omg','w').write(t)
    a=subprocess.run(['/tmp/tci/omg','--vm','red.omg'],capture_output=True,cwd='/tmp/w/ifc',timeout=30)
    b=subprocess.run(['/tmp/tci/omg','red.omg'],capture_output=True,cwd='/tmp/w/ifc',timeout=30)
    return a.stdout!=b.stdout
cases=re.findall(r'case (\d+) \{',src)
for n in range(37):
    t=re.sub(r'(?m)(case %d \{).*?(\}(?: \} \})?)$'%n,lambda m:m.group(1)+' '+m.group(2),src)
    if t!=src and differs(t): src=t
print(src)
