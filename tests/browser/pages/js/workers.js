// What the pages workers-*.html have in common. A case has a name and may take its time. All run at once, and
// what each has said is printed at the end, case by case: workers run side by side, and in no order.
const cases = []
const test = (name, f) => cases.push({ name, f, said: [] })
const alone = (name, f) => cases.push({ name, f, said: [], alone: true })   // when all others are done
const text = v => typeof v === 'string' ? v : v === undefined ? 'undefined' : JSON.stringify(v)
const made = (f, type = 'text/javascript') => URL.createObjectURL(new Blob([typeof f === 'function' ? `(${f})()` : f], { type }))
const pause = ms => new Promise(r => setTimeout(r, ms))
const plain = s => String(s).replace(/blob:[^ ',)]*/g, 'BLOB')
const where = s => plain(s).replace(/^data:.*/s, 'DATA').replace(/^http:.*\//, '')
const tries = (say, name, f) => { try { say(name, plain(String(f()))) } catch (e) { say(name, e.name + ': ' + plain(e.message)) } }

// A worker with this function for a script, or the script at this address. `say` hears its messages and errors until it says 'end'
// or could not begin (`done`); `failed` is for the first error
function hire(say, script, options) {
  const w = new Worker(typeof script === 'function' ? made(script) : script, options)
  w.failed = new Promise(r => w.addEventListener('error', r))
  w.done = new Promise(r => {
    w.addEventListener('message', e => e.data === 'end' ? r() : say(text(e.data)))
    w.addEventListener('error', e => {
      say('error', e.constructor.name, plain(e.message), where(e.filename), e.lineno, e.error, e.cancelable, e.bubbles)
      e.preventDefault()
      if (!(e instanceof ErrorEvent)) r()
    })
  })
  return w
}

async function run() {
  const take = async c => {
    const limit = new Promise(r => { c.limit = setTimeout(() => { c.said.push('NOT DONE'); r() }, 25000) })
    try { await Promise.race([c.f((...a) => c.said.push(a.map(text).join(' '))), limit]) } catch (e) { c.said.push('THREW ' + plain(e)) }
    clearTimeout(c.limit)
  }
  await Promise.all(cases.filter(c => !c.alone).map(take))
  for (const c of cases) if (c.alone) await take(c)
  for (const c of cases) { console.log('# ' + c.name); for (const line of c.said) console.log(line) }
}
