// static files of ../p; ?ms=N waits, ?s=404 says another status, ?t=type another type, ?o=* allows others
const http=require('http'),fs=require('fs'),path=require('path');
const T={'.html':'text/html','.js':'text/javascript','.mjs':'text/javascript','.json':'application/json','.css':'text/css'};
const root=path.resolve(process.argv[2]);
http.createServer((q,a)=>{const u=new URL(q.url,'http://x');const f=path.join(root,path.normalize(u.pathname));
 if(u.pathname==='/log'){a.writeHead(200,{'content-type':'text/plain'});return a.end(log.splice(0).join('\n'))}
 log.push([q.method,u.pathname,'ref='+(q.headers.referer||''),'origin='+(q.headers.origin||''),'cookie='+(q.headers.cookie||''),'mode='+(q.headers['sec-fetch-mode']||''),'dest='+(q.headers['sec-fetch-dest']||'')].join(' '));
 setTimeout(()=>{const h={'content-type':u.searchParams.get('t')||T[path.extname(f)]||'text/plain','cache-control':'no-store'};
 const o=u.searchParams.get('o'); if(o)h['access-control-allow-origin']=o; const c=u.searchParams.get('c'); if(c)h['set-cookie']=c;
 const csp=u.searchParams.get('csp'); if(csp)h['content-security-policy']=csp;
 let b;try{b=fs.readFileSync(f)}catch(e){a.writeHead(404,h);return a.end('no')} a.writeHead(+(u.searchParams.get('s')||200),h);a.end(b)},+(u.searchParams.get('ms')||0))}).listen(+process.argv[3]);
const log=[];
