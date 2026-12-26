# server.py PORT STORIES: every site, as a proxy; keeps what it heard, by page
import sys,json,threading
from http.server import BaseHTTPRequestHandler,ThreadingHTTPServer
from urllib.parse import urlsplit,unquote
S=[json.loads(l) for l in open(sys.argv[2])]; heard=[]
R=open('/tmp/w/cspd2/r.js').read()
PNG=__import__('base64').b64decode('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==')
class H(BaseHTTPRequestHandler):
    protocol_version='HTTP/1.1'
    def log_message(self,*a): pass
    def do_GET(self):
        u=self.path if '://' in self.path else 'http://'+self.headers['Host']+self.path
        p=urlsplit(u); h=[]; b=b''; code=200; t='text/plain'
        if p.path=='/heard': b=json.dumps(sorted(heard)).encode(); heard.clear()
        elif p.path.startswith('/page/'):
            s=S[int(p.path[6:])]; b=s['body'].encode(); t='text/html'; h=[('Content-Security-Policy',x) for x in s['head']]
        elif p.path=='/ok/r.js': b=R.encode(); t='text/javascript'
        elif p.path=='/ok/w.js': b=b'document.write(document.currentScript.getAttribute("data-w"))'; t='text/javascript'
        elif p.path=='/favicon.ico': code=404
        else:
            heard.append(u)
            if p.path=='/to': code=302; h=[('Location',p.query[2:])]
            elif p.path.endswith('.js'): t='text/javascript'; b=b'log("e "+document.currentScript.src)'
            elif p.path.endswith('.css'): t='text/css'; b=b'#s0{margin-right:21px}'
            elif p.path.endswith('.png'): t='image/png'; b=PNG
            else: b=b'text'
        self.send_response(code)
        for k,v in h+[('Content-Type',t),('Cache-Control','no-store'),('Access-Control-Allow-Origin','*'),('Content-Length',str(len(b))),('Connection','close')]: self.send_header(k,v)
        self.end_headers(); self.wfile.write(b); self.close_connection=True
ThreadingHTTPServer(('127.0.0.1',int(sys.argv[1])),H).serve_forever()
