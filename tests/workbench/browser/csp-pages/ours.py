import sys,subprocess,json,urllib.request
port,n,exe=sys.argv[1],int(sys.argv[2]),sys.argv[3]
import http.client
for i in range(n):
    o=subprocess.run([exe,'--console','--dump','--wait','1500','--proxy','127.0.0.1:'+port,f'http://www.one.test/page/{i}'],capture_output=True,text=True,timeout=30).stdout
    got=None
    for l in o.split('\n'):
        if l.startswith('GOT '): got=json.loads(l[4:])
    c=http.client.HTTPConnection('127.0.0.1',int(port)); c.request('GET','/heard'); print(json.dumps([got,json.loads(c.getresponse().read())]),flush=True)
