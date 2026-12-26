# the films of the seeds that equal libvpx: trimmed, compared again, the smallest 300
import glob,os,subprocess,sys,shutil
from concurrent.futures import ThreadPoolExecutor
fs=[f for s in sys.argv[2:] for f in sorted(glob.glob(f"/tmp/vpx/v9/rand/{s}/*.ivf")) if open(f+".ours").read().split()==open(f+".libvpx-vp9").read().split()]
print(len(fs),"films")
def trim(part): subprocess.run(["python3","-I","/tmp/vpx/v9/trim/trim.py","/tmp/vpx/v9/short2x",*part],check=True)
with ThreadPoolExecutor(3) as ex: list(ex.map(trim,[fs[i::12] for i in range(12)]))
def sums(f):
    s="/tmp/vpx/v9/short2x/"+os.path.basename(f)
    out=subprocess.run(["ffmpeg","-nostdin","-v","error","-c:v","libvpx-vp9","-i",s,"-autoscale","0","-fps_mode","passthrough","-f","framecrc","-"],capture_output=True,text=True)
    got=[l.split(",")[5].strip() for l in out.stdout.split("\n") if l and l[0]!="#"]
    return f,s,got,out.stderr!="",got==open(f+".libvpx-vp9").read().split()
good=[]
with ThreadPoolExecutor(3) as ex:
    for f,s,got,err,same in ex.map(sums,fs):
        if same and not err: good.append((os.path.getsize(s),s,got))
        else: print("not the same after trimming",f,err)
good.sort(); print(len(good),"good; sizes",good[0][0],good[len(good)//2][0],good[-1][0])
want=open("/tmp/vpx/v9/short2/sums.txt","w")
for z,s,got in good[:int(sys.argv[1])]:
    shutil.copy(s,"/tmp/vpx/v9/short2/"); print(os.path.basename(s),*got,file=want)
