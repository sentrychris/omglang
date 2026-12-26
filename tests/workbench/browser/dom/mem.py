import resource,subprocess,sys,time
t=time.time(); subprocess.run(sys.argv[1:],stdout=subprocess.DEVNULL,stderr=subprocess.DEVNULL); print("%.2f s, %d MB"%(time.time()-t,resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss/1024))
