# tm.py N CMD... : least and middle wall time of N runs, and the memory
import subprocess,sys,time,resource
n=int(sys.argv[1]); t=[]
for i in range(n):
    a=time.time(); subprocess.run(sys.argv[2:],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); t.append(time.time()-a)
t.sort(); print('%.3f %.3f s, %d MB'%(t[0],t[n//2],resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss//1024),' '.join(sys.argv[2:])[-60:])
