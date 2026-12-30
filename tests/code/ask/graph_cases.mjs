// node graph_cases.mjs WORKBENCH SEED COUNT > ../data/graph.json
//
// Histories made by chance, and which lines and colours the graph of VS Code 1.151.1 gives them: the function that works them out is taken from its
// file workbench.desktop.main.js (by the names it has in that version) and called with our histories. tests/code/graph_test.omg compares ours with them.
import fs from 'node:fs'
const src = fs.readFileSync(process.argv[2], 'utf8')
const from = src.indexOf('function SLr(s,o=new Map'), to = src.indexOf('function Eei(s,o,e){')
const k0 = src.indexOf('function ksn(s,o){'), k1 = src.indexOf('function d8i(s,o=1)')
let code = src.slice(from, to) + src.slice(k0, k1)
const names = `const u8="incoming-changes",yAe="outgoing-changes",t2e="scmGraph.historyItemRefColor",xei="scmGraph.historyItemRemoteRefColor",fLr=[1,2,3,4,5].map(i=>"scmGraph.foreground"+i);
const on=x=>structuredClone(x),X7=(a,b)=>((a%b)+b)%b,d=x=>x,qet=(a,f)=>{for(let i=a.length-1;i>=0;i--)if(f(a[i]))return i;return -1};`
const SLr = new Function(names + code + ';return SLr')()
let seed = Number(process.argv[3] || 1)
const rnd = n => { seed = (seed * 1103515245 + 12345) & 0x7fffffff; return (seed >> 8) % n }
const out = []
for (let n = 0; n < Number(process.argv[4] || 100); n++) {
  // made from the oldest on; tips are branches
  const count = 3 + rnd(24), all = [], tips = []
  for (let i = 0; i < count; i++) {
    const id = 'c' + i
    if (i === 0) { all.push({ id, parents: [] }); tips.push(id); continue }
    const what = rnd(10)
    let parents
    if (what < 5) { const t = rnd(tips.length); parents = [tips[t]]; tips[t] = id }
    else if (what < 7) { parents = [all[rnd(all.length)].id]; tips.push(id) }
    else if (tips.length > 1) { const a = rnd(tips.length); let b = rnd(tips.length); if (b === a) b = (b + 1) % tips.length; parents = [tips[a], tips[b]]; if (rnd(6) === 0 && tips.length > 2) { const e = tips.find((x, i) => i !== a && i !== b); parents.push(e) } tips[a] = id; if (rnd(2)) tips.splice(b, 1) }
    else { parents = [tips[0]]; tips[0] = id }
    all.push({ id, parents: [...new Set(parents)] })
  }
  const anc = id => { const seen = new Set(), todo = [id]; while (todo.length) { const x = todo.pop(); if (seen.has(x)) continue; seen.add(x); todo.push(...all[Number(x.slice(1))].parents) } return seen }
  const refs = []
  tips.forEach((t, i) => refs.push({ id: 'refs/heads/b' + i, name: 'b' + i, revision: t }))
  for (let i = 0; i < rnd(4); i++) refs.push({ id: 'refs/tags/t' + i, name: 't' + i, revision: 'c' + rnd(count) })
  const cur = refs[rnd(tips.length)]
  let remote = null, base = null, shared = ''
  if (rnd(3)) {
    remote = { id: 'refs/remotes/o/' + cur.name, name: 'o/' + cur.name, revision: rnd(3) ? 'c' + rnd(count) : cur.revision }
    refs.push(remote)
    const a = anc(cur.revision), b = anc(remote.revision), both = [...a].filter(x => b.has(x)).map(x => Number(x.slice(1))).sort((x, y) => y - x)
    shared = 'c' + both[0]
  }
  if (rnd(3) === 0) { base = { id: 'refs/remotes/o/base', name: 'o/base', revision: 'c' + rnd(count) }; refs.push(base) }
  const how = rnd(3), colors = {}
  colors[cur.id] = 'scmGraph.historyItemRefColor'
  if (remote) colors[remote.id] = 'scmGraph.historyItemRemoteRefColor'
  if (base) colors[base.id] = 'scmGraph.historyItemBaseRefColor'
  if (how === 0) for (const r of refs) if (!(r.id in colors)) colors[r.id] = null
  // what can be reached from what is shown
  const want = new Set()
  for (const r of refs) if (r.id in colors) for (const x of anc(r.revision)) want.add(x)
  let list = all.filter(c => want.has(c.id)).reverse()
  if (rnd(4) === 0) list = list.slice(0, 1 + rnd(list.length))
  const items = list.map(c => ({ id: c.id, parents: c.parents, refs: refs.filter(r => r.revision === c.id).map(r => ({ id: r.id, name: r.name })) }))
  const incoming = rnd(4) > 0, outgoing = rnd(4) > 0
  const map = new Map(Object.entries(colors).map(([k, v]) => [k, v === null ? undefined : v]))
  const got = SLr(items.map(c => ({ id: c.id, parentIds: c.parents, references: c.refs.map(r => ({ ...r })), subject: c.id })), map, cur, remote ?? undefined, base ?? undefined, incoming, outgoing, shared || undefined)
  const line = l => l.map(x => [x.id, x.color])
  out.push({ items, colors, current: cur, remote, base, shared, incoming, outgoing,
    rows: got.map(r => [r.historyItem.id, r.kind, line(r.inputSwimlanes), line(r.outputSwimlanes), r.historyItem.references?.map(x => [x.id, x.color ?? null]) ?? []]) })
}
console.log('[' + out.map(x => JSON.stringify(x)).join(',\n') + ']')
