import configparser,json,sys,random,subprocess
random.seed(5)
A=[" ","\t","\n","'",'"',"\\","a","b","é","=",":",";","#","[","]","\n  ","\n","=","\n[a]\n","\nb = ","x"]
cases=[''.join(random.choice(A) for _ in range(random.randint(0,16))) for _ in range(30000)]
open('inc.json','w').write('\n'.join(json.dumps(c) for c in cases))
