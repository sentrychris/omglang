# makes the test pages from the scratch pages
s=open('/tmp/w/dom/grow.html').read()
head,rest=s.split('<body>',1)
body,script=rest.split('<script>',1)
script=script.replace('let seed = +(location.hash.slice(1) || SEED); const STEPS = NSTEPS;','const PAGE = document.getElementById("r").outerHTML; let seed = 0;')
script=script.replace('let count = 0; const names = new Map(), all = [];','let count = 0, names = new Map(), all = [];')
script=script.replace('function learn(n) { know(n); for','function learn(n) { know(n); if (n.nodeName != "SCRIPT") for')
script=script.replace('learn(document);\n','',1)
a=script.index('const observers = [];'); b=script.index('function filter()')
script=script[:a]+'let observers = [], heard = [], walkers = [];\n'+script[b:]
script=script.replace('const lines = [];\nasync function run() { for (let i = 0; i < STEPS; i++)','let lines = [];\nasync function run(from, steps) {\n  seed = from; count = 0; names = new Map(); all = []; walkers = []; lines = [];\n  for (const o of observers) o.disconnect();\n  document.title = "x"; document.body.innerHTML = PAGE; learn(document);\n  observers = [0, 1, 2, 3].map(no => new MutationObserver((l, o) => { heard.push("  o" + no + (o === observers[no] ? "" : "!") + " " + l.map(show).join("; ")); }));\n  for (let i = 0; i < steps; i++)')
script=script.replace('console.log("end"); }\nrun();','}\n(async () => { for (const s of [SEEDS]) { console.log("seed " + s); await run(s, 45); } })();')
open('/tmp/w/dom/grown.html','w').write(head+'<body>'+body+'\n<script>'+script)
