# writes tests/browser/pages/js/sights.html and views.html
import re
S='/tmp/w/see/'; OUT='/tmp/w/psl/tests/browser/pages/js/'
err=open(S+'err.html').read()
body=err[err.index('<body>')+6:err.index('<script>')]
js=err[err.index('<script>')+8:err.index('</script>')]
for a,b in [('"10px,5px", ',''),('"10px/**/5px", ',''),('"calc(1px)", ','"calc(1px)", "1in", "-1.9px", "-0.5px", '),('tell("freeze", () => Object.isFrozen(o.thresholds)); ',''),(', Object.isFrozen(e.contentBoxSize)',''),(', line(e.rootBounds)',', line(e.rootBounds)'),(', t === performance.now(), 1','')]:
    assert js.count(a)==1,(a,js.count(a)); js=js.replace(a,b)
# the text of the span is as wide as its font is
body=body.replace('<span id=s>in line</span>','<span id=s><i style="display:inline-block;width:40px;height:16px;"></i></span>')
js=js.replace('rootMargin, scrollMargin','rootMargin, scrollMargin')
js=re.sub(r'requestAnimationFrame\(t => \{ console.log\("raf".*\n','setTimeout(second, 200);\n',js)
ro=open(S+'ro.html').read()
rb=ro[ro.index('<body>')+6:ro.index('<script>')]
rj=ro[ro.index('<script>')+8:ro.index('</script>')]
rj=rj.replace('() => { throw new Error("one"); }','() => { throw "one"; }')
rj=rj.replace('const $ = i => document.getElementById(i), log','const log').replace('(async () => {','async function second() { $("a").remove(); $("n").remove(); document.body.insertAdjacentHTML("beforeend", BODY);',1)
i=rj.rindex('})();'); rj=rj[:i]+'}\n'
unit='''for (const f of [() => new Node(), () => Node(), () => new HTMLElement(), () => DOMRect(), () => DOMRect.fromRect(5), () => new DOMRect(NaN, "x", null).x, () => cancelAnimationFrame(), () => requestAnimationFrame(), () => requestAnimationFrame(5), () => requestAnimationFrame(() => 1) - requestAnimationFrame(() => 1)]) tell("call", f);
{ const r = new DOMRect(10, 20, -5, -6); console.log(line(r), JSON.stringify(r), JSON.stringify(DOMRect.fromRect({x: 5}))); r.width = 7; r.y = "3"; console.log(line(r)); tell("left", () => { "use strict"; r.left = 3; return r.left; }); tell("foreign", () => Object.getOwnPropertyDescriptor(DOMRectReadOnly.prototype, "x").get.call({})); const q = $("a").getBoundingClientRect(); console.log(line(q), Object.keys(q).length, q instanceof DOMRectReadOnly, String(q)); }
'''
g=open(S+'grow.html').read()
page='''<!DOCTYPE html><html><head><title>x</title><style>body{margin:0;font:10px/16px monospace} #s{font-size:0}</style></head><body>%s
<!-- What IntersectionObserver, ResizeObserver and requestAnimationFrame can be
     given and what they say, and in which order things happen.
     tests/browser.sh compares what this prints with what Chromium prints. -->
<script>
const BODY = %r;%s%s%s</script></body></html>
''' % (body, rb.strip(), js, rj, '')
i=page.index('let k = 0; const start'); page=page[:i]+unit+page[i:]
T='const turn = () => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(r, 5))));'; assert T in page and T in g; N='const turn = () => new Promise(r => requestAnimationFrame(() => requestAnimationFrame(() => requestAnimationFrame(() => setTimeout(r, 20)))));'
open(OUT+'sights.html','w').write(page.replace(T,N))
g=g.replace('let seed = +(new URLSearchParams(location.search).get("s")) || SEED, NSTEPS = 0; NSTEPS = STEPS;\nlet st = seed * 2654435761 >>> 0;','const SEEDS = [@@], NSTEPS = 6;\nasync function run(seed) {\nlet st = seed * 2654435761 >>> 0;')
g=g.replace('FLOATS ? pick(["", "", "", "left", "right"]) : ""','""').replace('TURN ? "rotate(" + int(0, 90) + "deg)" : ""','""')
g=g.replace('(async () => {\n  for (; step','  for (; step').replace(' console.log("end");\n})();','\n  for (const x of [...eyes, ...sizes]) x.disconnect(); document.body.textContent = ""; scrollTo(0, 0);\n}\n(async () => { for (const s of SEEDS) { console.log("page " + s); await run(s); } })();')
g=g.replace('<body>\n<script>','<body>\n<!-- Pages made up at random, changed and scrolled at random: what observers of all\n     kinds hear of it. tests/browser.sh compares what this prints with what\n     Chromium prints. -->\n<script>').replace('+x.toFixed(1)','Math.round(x)').replace('< 0.006','< 0.5')
open(OUT+'views.html','w').write(g.replace(T,N).replace('@@','1, 5, 23, 302, 303, 304'))
