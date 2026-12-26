cd /tmp/w/idl; { echo '<!DOCTYPE html><title>x</title><body><script>var FACES='; cat names.json; cat <<'P'
;
var SKIP = /^(outerHTML|outerText|baseURI|lastModified|domain|URL|documentURI|location|defaultView|cookie|referrer|body|head|documentElement|readyState|currentScript|scripts|activeElement|styleSheets|fonts|implementation|children|childNodes|firstChild|lastChild|firstElementChild|lastElementChild|childElementCount|innerHTML|textContent|innerText|title|scrollingElement|all|visibilityState|hidden|parentNode|parentElement)$/;
var tags = 'a abbr area audio base body br button canvas caption col data datalist del details dialog dir div dl embed fieldset font form frame frameset h1 head hr html iframe img input label legend li link map marquee menu meta meter object ol optgroup option output p param picture pre progress q script select slot source span style table tbody td template textarea time title tr track ul video b'.split(' ');
var rep = {};
for (var t of tags) { var n = document.createElement(t).constructor.name; if (!rep[n]) rep[n] = t; }
rep.HTMLElement = rep.Element = 'b'; rep.HTMLMediaElement = 'audio';
var NS = 'http://www.w3.org/2000/svg';
for (var t of ['svg', 'a', 'path', 'use', 'image', 'g', 'rect', 'circle', 'text', 'line', 'linearGradient', 'stop', 'style', 'script', 'title']) { var n = document.createElementNS(NS, t).constructor.name; if (!rep[n]) rep[n] = '*' + t; }
rep.SVGElement = '*g';
var mk = t => t[0] == '*' ? document.createElementNS(NS, t.slice(1)) : document.createElement(t);
var vals = ['', 'abc', 'AUTO', '5', '-5', '0', '5.5', ' 7abc', '99999999999', '/p q', 'true', 'false', 'LTR', 'Text', 'plaintext-only', 'Eager', 'lazy', 'High', 'POST', 'Dialog', 'anonymous', 'use-credentials', 'no-referrer', 'origin', 'multipart/form-data', 'reset', 'Submit', 'date', 'off', 'on', 'no', 'done', 'metadata', 'none', '//x.y/?q#h', 'mailto:a@b', 'http://a b/', 'a  b', '65535', '1001', '3000000000'];
var sets = ['abc', 'true', '', true, false, 5, -5, 5.7, null, 0, undefined, 'AUTO', 'date', '/p q', 1e10, NaN, '12', 65536, 2147483648];
var show = v => v === null ? 'null' : typeof v === 'object' || typeof v === 'function' ? '{' + (v.constructor && v.constructor.name) + ('length' in v ? v.length : '') + '}' : typeof v === 'string' ? JSON.stringify(v) : String(v);
var tr = f => { try { return f(); } catch (x) { return '!' + (x.name || x); } };
var snap = el => { var o = []; for (var a of el.attributes) o.push(a.name + '=' + a.value); return o.join(',') || '-'; };
for (var iface in FACES) {
  if (!rep[iface]) { continue; }
  var t = rep[iface];
  for (var k of FACES[iface].split(' ')) {
    if (SKIP.test(k)) continue;
    var d = Object.getOwnPropertyDescriptor(window[iface].prototype, k);
    if (!d || !d.get) { console.log(iface + '.' + k + ' missing'); continue; }
    var name = iface + '.' + k;
    console.log(name + ' none ' + tr(() => show(mk(t)[k])));
    var names = new Set([k.toLowerCase()]);
    if (d.set) for (var v of sets) { var el = mk(t); var r = tr(() => { el[k] = v; return snap(el); }); var m = /^([a-z-]+)=/.exec(r); if (m) names.add(m[1]); console.log(name + ' set ' + show(v) + ' ' + r + ' > ' + tr(() => show(el[k]))); }
    for (var n of names) console.log(name + ' [' + n + '] ' + vals.map(v => tr(() => { var el = mk(t); el.setAttribute(n, v); return show(el[k]); })).join(' '));
  }
}
</script>
P
} > t/refl.html; bash tool/two.sh t/refl.html ${1:-40} ${2:-200}
