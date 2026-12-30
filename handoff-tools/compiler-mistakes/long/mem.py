"""mem.py SECONDS CMD...: run, then say exit code, seconds and largest memory on stderr"""
import sys,subprocess,resource,time
t=time.time()
try: r=subprocess.run(sys.argv[2:],timeout=float(sys.argv[1])).returncode
except subprocess.TimeoutExpired: r='timeout'
print('exit',r,'%.1fs'%(time.time()-t),resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss//1024,'MB',file=sys.stderr)
