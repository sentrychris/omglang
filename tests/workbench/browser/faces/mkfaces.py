import json,re,textwrap
n=json.load(open('/tmp/w/idl/names.json'))
SKIP=re.compile(r'^(lastModified|domain|cookie|referrer|activeElement|styleSheets|fonts|implementation|all|visibilityState|hidden|scrollingElement|selection(Start|End|Direction)|attributes|location)$')
lines=[]
for k,v in n.items():
    names=[x for x in v.split() if not SKIP.match(x)]
    if names: lines.append(k+': '+' '.join(names))
body='\n'.join('\n'.join(textwrap.wrap(l,150,subsequent_indent='  ')) for l in lines)
page='''<!DOCTYPE html>
<html lang=en><head><meta charset=utf-8><title>What stands on the prototypes of elements</title>
<!-- Every property in the list below: where it stands, what it says of an
     element that has just been made, what becomes of 18 values that are
     written into it, and what it makes of 40 values of its attribute. A line
     holds an interface, then a number for all of that for each property;
     set `all` to see what a number stands for. The answers are Chromium's.
     Goes with tools/browser/faces.omg. -->
</head><body>
<script type=text/plain id=list>
'''+body+'''
</script>
<script>
var all = '';     // the name of an interface, to see its answers one by one
var NS = 'http://www.w3.org/2000/svg';
var tags = 'a abbr area audio base body br button canvas caption col data datalist del details dialog dir div dl embed fieldset font form frame frameset h1 head hr html iframe img input label legend li link map marquee menu meta meter object ol optgroup option output p param picture pre progress q script select slot source span style table tbody td template textarea time title tr track ul video b'.split(' ');
var drawn = 'svg a path use image g rect circle text line linearGradient stop style script title'.split(' ');
var made = {HTMLElement: 'b', Element: 'b', Node: 'b', HTMLMediaElement: 'audio'};
var make = t => t[0] == '*' ? document.createElementNS(NS, t.slice(1)) : document.createElement(t);
for (var t of [...tags, ...drawn.map(t => '*' + t)]) made[make(t).constructor.name] ||= t;
made.SVGElement = '*g';
var values = ['', 'abc', 'AUTO', '5', '-5', '0', '5.5', ' 7abc', '99999999999', '/p q', 'true', 'false', 'LTR', 'Text', 'plaintext-only', 'Eager', 'lazy', 'High', 'POST', 'Dialog', 'anonymous', 'use-credentials', 'no-referrer', 'origin', 'multipart/form-data', 'reset', 'Submit', 'date', 'off', 'on', 'no', 'done', 'metadata', 'none', '//x.y/?q#h', 'mailto:a@b', 'a  b', '65535', '1001', 'http:'];
var written = ['abc', 'true', '', true, false, 5, -5, 5.7, 0, 'AUTO', 'date', '/p q', 1e10, NaN, '12', 65536, 2147483648];
var show = v => v === null ? 'null' : typeof v == 'object' ? '{' + v.constructor.name + ('length' in v ? v.length : '') + '}' : typeof v == 'string' ? JSON.stringify(v.replace(location.href.replace(/[^/]*$/, ''), 'HERE/')) : String(v);
var tried = f => { try { return f() } catch (e) { return '!' + e.name } };
var attrs = el => [...el.attributes].map(a => a.name + '=' + a.value).join() || '-';
var number = text => { var h = 7; for (var i = 0; i < text.length; i++) h = Math.imul(h ^ text.charCodeAt(i), 16777619); return (h >>> 0).toString(36) };
for (var line of document.getElementById('list').textContent.trim().replace(/\\n  /g, ' ').split('\\n')) {
  var [face, names] = line.split(': '), out = [], proto = window[face].prototype, tag = made[face];
  for (var name of names.split(' ')) {
    var d = Object.getOwnPropertyDescriptor(proto, name), got = [];
    var note = (...a) => { got.push(a.join(' ')) };
    note(face, name, !!d && [typeof d.get, d.get && d.get.name, d.set && d.set.name + d.set.length, d.enumerable, d.configurable], name in proto, tried(() => proto[name]));
    if (tag && d && d.get) {
      note('new', tried(() => show(make(tag)[name])));
      var attributes = new Set([name.toLowerCase()]);
      if (d.set) for (var v of written) {
        var el = make(tag), now = tried(() => { el[name] = v; return attrs(el) }), found = /^([a-z-]+)=/.exec(now);
        if (found) attributes.add(found[1]);
        note('=', show(v), now, tried(() => show(el[name])));
      }
      for (var a of attributes) for (var v of values) note(a, v, tried(() => { var el = make(tag); el.setAttribute(a, v); return show(el[name]) }));
    }
    if (face == all) got.forEach(g => console.log(g));
    out.push(name + ' ' + number(got.join('\\n')));
  }
  console.log(face + (tag ? ' <' + tag + '>' : '') + ' ' + out.join(', '));
}
</script>
'''
open('/tmp/w/psl/tests/browser/pages/js/faces.html','w').write(page)
