const [, seed, step] = /page=(\d+)\.(\d+)/.exec(location.search).map(Number);
let state = (seed * 7919 + step * 104729 + 12345) >>> 0;
function rnd(n) { state = (state + 0x6D2B79F5) >>> 0; let t = state; t = Math.imul(t ^ t >>> 15, t | 1); t ^= t + Math.imul(t ^ t >>> 7, t | 61); return ((t ^ t >>> 14) >>> 0) % n; }
const pick = l => l[rnd(l.length)];
const users = { a: 'anna:secret', b: 'bob:pass%3Aword', c: '%C3%A7%C3%A9%E2%82%AC:%C3%9F%22%5Cx', d: 'dora' };
const kinds = location.hash === '' ? ['basic', 'basic', 'md5', 'stale', 'sha', 'both', 'old', 'sess'] : location.hash.slice(1).split(',');
const path = () => '/' + pick(['a', 'b', 'c', 'd']) + '-' + pick(kinds) + '/' + pick(['', 'x', 'x/', 'x/y', 'x/y/z', 'w/', 'w/q']);
const host = () => pick(WHERE);
const WHERE = [location.origin, location.origin, location.origin, location.origin, 'http://127.0.0.1:8791', 'http://127.0.0.1:8790'].concat(/far/.test(location.search) ? ['http://localhost:8790', 'http://localhost:8791'] : []);
let n = 0;
const query = () => '?r=' + step + '.' + n++ + '&from=1' + (rnd(5) ? '' : '&go=' + encodeURIComponent(host() + path() + '?r=' + step + '.' + n + 'g&from=1'));
const login = p => users[p[1]];
async function one() {
    const p = path(), how = pick(['fetch', 'fetch', 'xhr', 'xhr', 'xhrlogin']), to = host() + p + query() + '&' + how;
    if (how === 'fetch') {
        const o = { credentials: pick(['include', 'same-origin', 'omit', 'include']), method: pick(['GET', 'GET', 'POST', 'HEAD']) };
        if (o.method === 'POST') o.body = 'b' + n;
        if (!rnd(6) && /own/.test(location.search)) o.headers = { Authorization: 'Basic ' + btoa(pick(['anna:secret', 'bob:no'])) };
        try { await (await fetch(to, o)).text(); } catch (e) { }
    } else if (how === 'img') {
        await new Promise(done => { const i = new Image; i.onload = i.onerror = done; i.src = to; });
    } else {
        await new Promise(done => {
            const x = new XMLHttpRequest; x.onloadend = done;
            if (how === 'xhrlogin') { const [u, w] = decodeURIComponent(login(p)).split(/:(.*)/); x.open('GET', to, true, u, pick([w, w, 'wrong'])); }
            else { x.open(pick(['GET', 'POST']), to); }
            x.withCredentials = !rnd(2); x.send();
        });
    }
}
(async () => {
    for (let i = 0; i < 5; i++) await one();
    if (step >= 6) { document.title = 'end'; return; }
    const p = path(), next = '?page=' + seed + '.' + (step + 1) + (/far/.test(location.search) ? '&far' : '') + location.hash;
    const base = 'http://' + (rnd(3) ? login(p) + '@' : '') + '127.0.0.1:' + pick([8790, 8790, 8790, 8791]);
    location.href = base + p + next;
})();
