// For writing.html, writing-own.html and writing-keys.html: a part of a page that can be written on, and what
// is to be seen in it. A case is some HTML with [ and ] where the selection begins and ends, and what is done.

function put(host, html) {
  host.innerHTML = html
  const found = {}
  const walk = n => {
    if (n.nodeType === 3) {
      let i
      while ((i = n.data.search(/[\[\]{}]/)) >= 0) {
        const c = n.data[i]
        if (c === '[' || c === ']') { n.deleteData(i, 1); found[c] = [n, i] }
        else {
          const up = n.parentNode; let at = [...up.childNodes].indexOf(n)
          if (n.data.length === 1) { n.remove(); found[c === '{' ? '[' : ']'] = [up, at]; const k = up.childNodes[at]; if (k) { mark(k) } return }
          if (i === 0) { n.deleteData(0, 1); found[c === '{' ? '[' : ']'] = [up, at] } else { n.deleteData(i, 1); if (i < n.data.length) n.splitText(i); found[c === '{' ? '[' : ']'] = [up, at + 1] }
        }
      }
    } else for (let k = n.firstChild; k;) { const next = k.nextSibling; walk(k); k = next && next.parentNode === n ? next : null }
  }
  const mark = walk
  walk(host)
  const a = found['['] || found[']'], z = found[']'] || a
  if (a) getSelection().setBaseAndExtent(a[0], a[1], z[0], z[1])
}
// what is to be seen, line by line: the blocks around it, letters with their looks, the caret
function lines(host) {
  const s = getSelection(), out = []; let line = null, space = true, look = ''
  const marks = s.rangeCount ? [[s.anchorNode, s.anchorOffset, '['], [s.focusNode, s.focusOffset, ']']] : []
  const start = () => { if (!line) { line = { path: path, text: [], marks: [], open: false }; space = true } }
  let path = ''
  const mark = (n, i) => { for (const m of marks) if (m[0] === n && m[1] === i) { start(); line.marks.push([line.text.length, m[2]]) } }
  const end = () => {
    if (!line) return
    if (space && line.text.length && line.text[line.text.length - 1].c === ' ' && line.text[line.text.length - 1].w) line.text.pop()
    if (line.text.length || line.open || line.marks.length) {
      let t = '', l = ''
      for (let i = 0; i <= line.text.length; i++) {
        t += line.marks.filter(m => Math.min(m[0], line.text.length) === i).map(m => m[1]).join('').replace('][', '[]')
        const x = line.text[i]; if (x) { if (x.l !== l) { l = x.l; t += '{' + l + '}' } t += x.c }
      }
      out.push((line.path || '-') + (line.text.length || line.open ? ' ' : '? ') + t)
    }
    line = null
  }
  const looks = n => {
    const c = getComputedStyle(n); let r = (parseInt(c.fontWeight) >= 600 ? 'b' : '') + (c.fontStyle === 'italic' ? 'i' : '')
    let u = 0, k = 0, a = 0, v = ''; for (let p = n; p && p !== host; p = p.parentNode) { const d = getComputedStyle(p); if (/underline/.test(d.textDecorationLine)) u = 1; if (/line-through/.test(d.textDecorationLine)) k = 1; if (p.localName === 'a') a = 1; if (!v && /super|sub/.test(d.verticalAlign)) v = d.verticalAlign }
    return r + (u ? 'u' : '') + (k ? 's' : '') + (a ? 'a' : '') + (v ? '^' + v : '') + (c.color === 'rgb(0, 0, 0)' || a ? '' : c.color.replace(/rgb|[ ()]/g, '#')) + (c.fontSize === '10px' ? '' : c.fontSize)
  }
  const go = (n) => {
    if (n.nodeType === 3) {
      const l = looks(n.parentNode), pre = /pre/.test(getComputedStyle(n.parentNode).whiteSpace)
      for (let i = 0; i <= n.data.length; i++) {
        if (i < n.data.length && !pre && / |\n/.test(n.data[i])) { mark(n, i); if (!line || space) continue; line.text.push({ c: ' ', l, w: 1 }); space = true; continue }
        mark(n, i); if (i === n.data.length) break
        start(); line.text.push({ c: n.data[i].replace('\u00a0', ' ').replace(/\n/g, '~'), l }); space = false
      }
      return
    }
    if (n.nodeType !== 1) return
    const t = n.localName
    if (t === 'br') { start(); line.open = true; end(); return }
    if (t === 'img') { start(); line.text.push({ c: '*', l: '' }); space = false; return }
    const inline = n !== host && /inline|contents/.test(getComputedStyle(n).display), was = path
    if (!inline) { end(); if (n !== host) path += '/' + t }
    if (t === 'hr') { out.push(path); path = was; return }
    for (let i = 0; i < n.childNodes.length; i++) { mark(n, i); go(n.childNodes[i]) }
    mark(n, n.childNodes.length)
    if (!inline) { end(); path = was }
  }
  go(host); return out.join(' | ')
}
// back to the start and forth again
function all(host, first) {
  const last = host.innerHTML; let n = 0
  while (n < 40 && host.innerHTML !== first && document.execCommand('undo')) n++
  const a = host.innerHTML === first ? '' : ' UNDO ' + host.innerHTML + ' WAS ' + first
  for (let i = 0; i < n; i++) document.execCommand('redo')
  const b = host.innerHTML === last ? '' : ' REDO ' + host.innerHTML + ' WAS ' + last
  return n + a + b
}
// (without spaces at the end)
function say(text) { console.log(text.trimEnd()) }

// a number for a long text
function sum(text) { let n = 7; for (const c of text) n = (n * 31 + c.codePointAt(0)) % 1000003; return n }

// what the events say of it
const heard = []
function listen(host) {
  for (const name of ['beforeinput', 'input']) host.addEventListener(name, e => heard.push((name === 'input' ? '' : '?') + e.inputType + (e.data === null ? '' : '=' + e.data.replace(/ /g, '_'))))
}
function said() { return heard.length ? '   ' + heard.splice(0).join(' ') : '' }
function host() {
  const h = document.createElement('div')
  h.contentEditable = 'true'
  h.style.cssText = 'width: 400px; outline: none'
  document.body.append(h)
  listen(h)
  return h
}

// commands, one after the other. Of the cases with "long" there are only the end and a sum
function run(cases) {
  const h = host()
  cases.forEach(([html, steps, long], n) => {
    getSelection().removeAllRanges()
    h.focus(); put(h, html); said()
    const first = h.innerHTML; let all_said = ''
    for (const s of steps) {
      let r
      try {
        r = s[0] === 'undoall' ? all(h, first) : s[0] === 'move' ? getSelection().modify(s[1], s[2], s[3]) :
          s[0] === 'state' ? document.queryCommandState(s[1]) + ' ' + document.queryCommandValue(s[1]) + ' ' + document.queryCommandEnabled(s[1]) :
          document.execCommand(s[0], false, s[1])
      } catch (e) { r = 'ERROR ' + e.message }
      const line = s.join(' ').replace(/\n/g, '\\n') + (r === undefined ? '' : ' ' + r) + ' => ' + lines(h) + said()
      if (long) all_said += line + '\n'; else say(n + ' ' + line)
    }
    if (long) say(n + ' ' + sum(all_said) + ' ' + lines(h))
  })
}

// keys: F8 begins the next case
function keys(cases) {
  const h = host(); let n = -1
  addEventListener('keydown', e => {
    if (e.key !== 'F8') return
    e.preventDefault(); n++
    if (n >= cases.length) return
    getSelection().removeAllRanges(); h.blur(); h.focus(); put(h, cases[n][0])
    if (!getSelection().rangeCount) getSelection().collapse(h, 0)
    said()
  })
  addEventListener('keyup', e => {
    if (/^(F8|Shift|Control|Alt)$/.test(e.key)) return
    say(n + ' ' + (e.ctrlKey ? '^' : '') + (e.shiftKey ? '+' : '') + e.key + ' => ' + lines(h) + said())
  })
  addEventListener('mouseup', () => setTimeout(() => say(n + ' up => ' + lines(h) + ' ' + (document.activeElement === h ? 'here' : 'elsewhere'))))
}
