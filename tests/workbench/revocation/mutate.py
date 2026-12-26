import subprocess,shutil,os,sys
from concurrent.futures import ThreadPoolExecutor
SRC='/tmp/w/rev'; F='tools/browser/revoked.omg'; s=open(f'{SRC}/{F}').read()
M=[
(' or t[2] != length(b) {\n        broken()',' {\n        broken()'),
('if t[0] != 0x03 or t[2] <= t[1] or b[t[1]] != 0 {','if t[0] != 0x03 {'),
('current := c.not_before <= now + CLOCK_ERROR and now <= c.not_after','current := true'),
('c.issuer == by.subject and c.eku != false','c.eku != false'),
('"1.3.6.1.5.5.7.3.9" in c.eku','true'),
('not c.unknown and (c.usage','(c.usage'),
(' and x509.signed_by(c, by)',''),
('content(b, parts[3]) != c.serial','false'),
('return issuer == sha.sha1(c.issuer) and key == sha.sha1(by.key)','return issuer == sha.sha1(c.issuer)'),
('return issuer == sha.sha1(c.issuer) and key == sha.sha1(by.key)','return key == sha.sha1(by.key)'),
('return name != "" and issuer','return issuer'),
('if content(b, top[0]) != to_bytes([0]) or length(top) != 2 {','if length(top) != 2 {'),
('from > now + CLOCK_ERROR or until < now','until < now'),
('from > now + CLOCK_ERROR or until < now','from > now + CLOCK_ERROR'),
('if not believed {','if false {'),
('if s[1][0] == 0x80 {','if s[1][0] != 0xA1 {'),
('''            if extension_at(b, e)[1] {
                return NOTHING_SAID
            }
        }
    }
    for one''','''        }
    }
    for one'''),
('said[0] != "good" and c.must_staple','c.must_staple and false'),
('''    if b[f[i][3]:f[i][2]] != b[parts[1][3]:parts[1][2]] {''','''    if false {'''),
('            } elif e[1] {','            } elif false {'),
('                if extension_at(b, t)[1] {','                if false {'),
('l.users := b[part[1]] != 0','l.users := false'),
('l.cas := b[part[1]] != 0','l.cas := false'),
('tag == 0x83 or b[part[1]] != 0','b[part[1]] != 0'),
('tag == 0x83 or b[part[1]] != 0','tag == 0x83'),
('if l.issuer != c.issuer or l.from','if l.from'),
('l.from > now + CLOCK_ERROR or l.until < now','l.until < now'),
('l.from > now + CLOCK_ERROR or l.until < now','l.from > now + CLOCK_ERROR'),
('(l.users and c.ca) or (l.cas and not c.ca)','(l.users and c.ca)'),
('(l.users and c.ca) or (l.cas and not c.ca)','(l.cas and not c.ca)'),
('                return true\n            }\n        }\n        return false','                return true\n            }\n        }\n        return true'),
('by.usage >= 0 and (by.usage & 2) == 0','false'),
('if not x509.verify(by, l.kind, l.hash, l.b[l.signed[3]:l.signed[2]], l.sig) {','if false {'),('if not is_old(address, now) {','if true {'),('return ["revoked", when, from]','return when == false ? NOTHING_SAID : ["revoked", when, from]'),
('one[1] - one[0] == n and b[one[0]:one[1]] == serial','b[one[0]:one[1]] == serial'),
('if i == 0 and proof != none {','if false {'),('if proof > now - KEEP {','if true {'),('if proof > now - KEEP {','if false {'),('ask := none','break'),('if have != false and l.from < have.from {','if false {'),('if now < kept[address][1] {','if true {'),('now + TRY_AGAIN\n        return have\n    }\n    # An','now\n        return have\n    }\n    # An'),('return when\n','return when == false ? none : when\n'),('if when != none {','if when != none and when != 0 {'),('x509.refuse(chain[found[0]], found[1])',''),('if again[0] != "" {','if true {'),('if found[0] <= 0 {','if true {'),
('loop i + 1 < length(chain) {','loop i < 1 and i + 1 < length(chain) {'),
('if i != length(f) {','if false {'),
('if l.signer == by.key {','if false {'),

]
def one(k):
    a,b=M[k]
    if s.count(a)<1: return k,a,'NOT IN THE SOURCE'
    d=f'/tmp/w/mut/{k}'; shutil.rmtree(d,ignore_errors=True); os.makedirs(d+'/tests'); shutil.copytree(f'{SRC}/tools/browser',d+'/tools/browser'); shutil.copytree(f'{SRC}/tests/browser',d+'/tests/browser',ignore=shutil.ignore_patterns('wycheproof','js','pages'))
    open(f'{d}/{F}','w').write(s.replace(a,b,1))
    r=subprocess.run(['/tmp/prev5/bin/omg','--build','tests/browser/check.omg','check'],cwd=d,capture_output=True,text=True)
    if r.returncode: return k,a,'does not build '+(r.stdout+r.stderr)[:200]
    r=subprocess.run(['./check','revoked','tests/browser/revoked.txt'],cwd=d,capture_output=True,text=True,timeout=100)
    w=open(f'{SRC}/tests/browser/want/revoked.txt').read().split('\n'); g=r.stdout.split('\n')
    n=[x.split(':')[0] for x,y in zip(w,g) if x!=y]
    shutil.rmtree(d); return k,a+'  ->  '+b,('found by '+', '.join(n[:4])) if n else '*** NOT FOUND'
with ThreadPoolExecutor(4) as ex:
    for k,a,v in ex.map(one,range(len(M))): print(k,repr(a[:110]),v)
