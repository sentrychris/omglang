const { chromium } = require(process.env.NODE_PATH + '/playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage();
  await p.route('http://t.test/**', r => r.fulfill({ contentType: 'text/html', body: '<!DOCTYPE html><p>' }));
  await p.goto('http://t.test/dir/page');
  const out = await p.evaluate(() => {
    const tags = 'a abbr area article audio b base blockquote body br button canvas caption center col colgroup data datalist dd del details dfn dialog dir div dl dt em embed fieldset font form frame frameset h1 head hr html iframe img input ins label legend li link map marquee menu meta meter object ol optgroup option output p param picture pre progress q rp script select slot source span style summary table tbody td template textarea tfoot th thead time title tr track ul video'.split(' ');
    const rep = {};
    for (const t of tags) { const n = document.createElement(t).constructor.name; if (!rep[n]) rep[n] = t; }
    rep.HTMLElement = 'b'; rep.Element = 'b'; rep.HTMLMediaElement = 'audio'; rep.HTMLTableCellElement = 'td'; rep.HTMLTableColElement='col'; rep.HTMLModElement='del'; rep.HTMLQuoteElement='q'; rep.HTMLTableSectionElement='tbody'; rep.HTMLHeadingElement='h1';
    const vals = ['', 'abc', 'AUTO', '5', '-5', '0', '5.5', ' 7abc', '99999999999', '/p q', 'true', 'false'];
    const res = {};
    for (const [iface, t] of Object.entries(rep)) {
      const pr = window[iface].prototype;
      res[iface] = { tag: t, attrs: {} };
      for (const k of Object.getOwnPropertyNames(pr)) {
        const q = Object.getOwnPropertyDescriptor(pr, k); if (!q.get || k.startsWith('on')) continue;
        const e = { set: !!q.set };
        const mk = () => document.createElement(t);
        const snap = el => { const o = {}; for (const a of el.attributes) o[a.name] = a.value; return o; };
        const show = v => v === null ? 'null' : typeof v === 'object' || typeof v === 'function' ? '{' + (v.constructor && v.constructor.name) + '}' : typeof v === 'string' ? JSON.stringify(v) : String(v);
        const tr = f => { try { return f(); } catch (x) { return '!' + (x.name || x); } };
        let el = mk(); e.none = tr(() => show(el[k]));
        if (q.set) {
          e.sets = {};
          for (const v of ['abc', 'true', '', true, false, 5, -5, 5.7, null, 0]) { el = mk(); const r = tr(() => { el[k] = v; const s = snap(el); return Object.entries(s).map(x => x.join('=')).join(',') || '-'; }); e.sets[show(v)] = r + ' > ' + tr(() => show(el[k])); }
        }
        const names = new Set([k.toLowerCase()]);
        for (const r of Object.values(e.sets || {})) { const m = /^([a-z-]+)=/.exec(r); if (m) names.add(m[1]); }
        e.gets = {};
        for (const n of names) { const r = {}; for (const v of vals) { el = mk(); r[v] = tr(() => { el.setAttribute(n, v); return show(el[k]); }); } e.gets[n] = r; }
        res[iface].attrs[k] = e;
      }
    }
    return res;
  });
  require('fs').writeFileSync('probe.json', JSON.stringify(out));
  await b.close();
})();
