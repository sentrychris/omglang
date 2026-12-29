// What a page of frames-hands.html hears of the mouse and the keys. The title of the page of the window has it all, F9 begins
// anew, and with F8 the page that hears it says which element has the keys and how far it is scrolled.
const me = document.currentScript.dataset.name
const hear = what => top.postMessage(me + ' ' + what, '*')
const who = t => t === window ? 'window' : t === document ? 'document' : t ? t.id || t.tagName.toLowerCase() : 'nothing'
for (const kind of ['mousedown', 'mouseup', 'click', 'dblclick', 'contextmenu', 'mouseover', 'mouseout', 'focus', 'blur', 'input', 'change'])
  addEventListener(kind, e => hear(kind.replace('mouse', '') + ' ' + who(e.target) + (e.clientX !== undefined && kind !== 'contextmenu' ? ' ' + e.clientX + ',' + e.clientY : '') + (kind === 'input' ? '=' + e.target.value : '')), true)
addEventListener('keydown', e => {
  if (e.key === 'F8' || e.key === 'F9') e.preventDefault()
  if (e.key === 'F8') { hear('has ' + who(document.activeElement) + ' ' + document.hasFocus() + ' ' + scrollY) }
  else if (e.key === 'F9') hear('go')
  else if (e.key !== 'Shift') hear('key ' + e.key)
}, true)
if (top === window) {
  // (each page has a process of its own, so only what one of them says has an order)
  const pages = ['top', 'A', 'B', 'C'], of = line => pages.indexOf(line.split(' ')[0])
  let heard = [], n = 0
  onmessage = e => {
    if (e.data.endsWith(' go')) { heard = []; document.title = ++n + '.' } else { heard.push(e.data); document.title = n + '. ' + heard.sort((a, b) => of(a) - of(b)).join('; ') }
  }
}
