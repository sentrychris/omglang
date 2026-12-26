// pages c0.. each with a policy
const fs=require('fs');const P=["script-src 'self'","script-src 'nonce-a'","script-src 'nonce-a' 'strict-dynamic'","script-src 'self' 'unsafe-inline'","script-src http://localhost:8770 'nonce-a'","script-src 'unsafe-inline' http://127.0.0.1:8770/net/","script-src 'strict-dynamic' 'nonce-a' 'self'","default-src 'none'; script-src 'nonce-a' data: blob:","script-src 'nonce-a' 'sha256-HASH1' 'sha256-HASH2'","script-src 'self' 'nonce-a' 'unsafe-eval'"];
const sha=t=>require('crypto').createHash('sha256').update(t).digest('base64');
const in1="import('./csp/two.js?from=hashed').then(m=>L('hashed got',m.t),e=>L('hashed no',e.message))",in2="import {t} from './csp/two.js?from=inline';L('inline hashed',t)";
P.forEach((p,i)=>{p=p.replace('HASH1',sha(in1)).replace('HASH2',sha(in2));
const W=n=>`onload="" id=${n}`;
fs.writeFileSync(`p/c${i}.html`,`<!DOCTYPE html><meta charset=utf-8><meta http-equiv="Content-Security-Policy" content="${p.replace(/"/g,'&quot;')}">
<script nonce=a>L=(...a)=>console.log(a.join(' | '));addEventListener('securitypolicyviolation',e=>L('violation',e.effectiveDirective,e.blockedURI));
addEventListener('error',e=>{if(e.target!==window)L('failed',e.target.id)},true);addEventListener('load',e=>{if(e.target!==document)L('loaded',e.target.id)},true)</script>
<script nonce=a type=importmap>{"imports":{"named":"./csp/two.js?from=map"}}</script><script type=importmap>{"imports":{"other":"./csp/two.js?from=map2"}}</script>
<script type=module id=m1 src="csp/one.js?x=1"></script><script type=module id=m2 nonce=a src="csp/one.js?x=2"></script><script type=module id=m3 nonce=b src="http://localhost:8770/csp/one.js?o=*"></script>
<script type=module id=m4 nonce=a src="http://localhost:8770/csp/one.js?o=*&x=3"></script>
<script type=module id=i1>import {t} from './csp/two.js?from=i1';L('inline',t)</script><script type=module id=i2 nonce=a>import {t} from './csp/two.js?from=i2';L('inline nonce',t);import('./csp/two.js?from=i2d').then(m=>L('dyn',m.t),e=>L('dyn no',e.message))</script>
<script type=module id=i3>${in2}</script><script id=i4>${in1}</script>
<script nonce=a>import('named').then(m=>L('named',m.t),e=>L('named no',e.message));import('other').then(m=>L('other',m.t),e=>L('other no',e.message));
import('data:text/javascript,export const t=7').then(m=>L('data',m.t),e=>L('data no'));import(URL.createObjectURL(new Blob(['export const t=8'],{type:'text/javascript'}))).then(m=>L('blob',m.t),e=>L('blob no'));
const s=document.createElement('script');s.type='module';s.id='made';s.src='csp/one.js?made=1';document.head.append(s);const s2=document.createElement('script');s2.type='module';s2.id='made2';s2.textContent="import './csp/two.js?from=made2';L('made inline')";document.head.append(s2);
import('./csp/none.js').catch(e=>L('none',e.message));try{eval('import("./csp/two.js?from=eval").then(m=>L("eval",m.t),e=>L("eval no"))')}catch(e){L('no eval')}
setTimeout(()=>{try{new Function('import("./csp/two.js?from=fn").then(m=>L("fn",m.t),e=>L("fn no"))')()}catch(e){L('no fn')}},50)</script>`)});
fs.mkdirSync('p/csp',{recursive:true});fs.writeFileSync('p/csp/one.js',"import {t} from './two.js?from=one'+''".replace("+''",'')+";L('one',import.meta.url,t);import('./two.js?from=oned').then(m=>L('one dyn',m.t),e=>L('one dyn no',e.message))");fs.writeFileSync('p/csp/two.js',"export const t=import.meta.url.split('?')[1]");
