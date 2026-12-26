const { chromium } = require(process.env.NODE_PATH + '/playwright');
(async () => {
  const b = await chromium.launch(); const p = await b.newPage();
  await p.goto('about:blank');
  const out = await p.evaluate(() => {
    const res = {};
    for (const name of Object.getOwnPropertyNames(window)) {
      const d = Object.getOwnPropertyDescriptor(window, name);
      const f = d.value;
      if (typeof f !== 'function' || !f.prototype || !/^[A-Z]/.test(name)) continue;
      const pr = f.prototype, up = Object.getPrototypeOf(f);
      const e = { up: up && up.name || '', len: f.length, attrs: [], methods: [], consts: [], stat: [], sym: [] };
      for (const k of Reflect.ownKeys(pr)) {
        const q = Object.getOwnPropertyDescriptor(pr, k), key = typeof k === 'symbol' ? k.toString() : k;
        if (k === 'constructor') continue;
        if (typeof k === 'symbol') { e.sym.push(key + (q.get ? ' get' : typeof q.value === 'string' ? '=' + q.value : '')); continue; }
        if (q.get) e.attrs.push(k + (q.set ? '!' : '') + (q.enumerable ? '' : '~'));
        else if (typeof q.value === 'function') e.methods.push(k + '/' + q.value.length + (q.enumerable ? '' : '~'));
        else e.consts.push(k + '=' + q.value);
      }
      for (const k of Object.getOwnPropertyNames(f)) {
        if (['length', 'name', 'prototype', 'arguments', 'caller'].includes(k)) continue;
        const q = Object.getOwnPropertyDescriptor(f, k);
        e.stat.push(typeof q.value === 'function' ? k + '/' + q.value.length : k + '=' + String(q.value).slice(0, 20));
      }
      res[name] = e;
    }
    const win = [];
    for (const k of Object.getOwnPropertyNames(window)) { const d = Object.getOwnPropertyDescriptor(window, k); win.push(k + (d.get ? (d.set ? '!' : '') : typeof d.value === 'function' ? '/' + d.value.length : '=')); }
    return [res, win];
  });
  require('fs').writeFileSync('idl.json', JSON.stringify(out));
  console.log(Object.keys(out[0]).length, out[1].length);
  await b.close();
})();
