// The trees that Chromium makes of HTML, most of it in disorder.
//
//     node tests/browser/trees/trees.js FILE                       fills in the answers of FILE anew
//     node tests/browser/trees/trees.js --random SEED N            makes N texts up
//     node tests/browser/trees/trees.js --cases OUT FILE.dat...    takes them from html5lib-tests
//
// Each text is a line: the element that it stands in ("-" for a whole
// page), a tab, and the text as a JSON string. The line after it begins
// with "= " and has the tree: name[attribute="value"](what is in it), text
// as a JSON string, !"a comment", ?"target" "text", %name "public" "system"
// for a doctype, {} around what a <template> holds, "svg:" and "math:" in
// front of the names of drawings and formulas.
// Needs Playwright with its Chromium.
const { chromium } = require('playwright')
const fs = require('fs')

let state = 1
const below = n => {
  state = (state + 0x6D2B79F5) | 0
  let t = Math.imul(state ^ state >>> 15, 1 | state)
  t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
  return ((t ^ t >>> 14) >>> 0) % n
}
const pick = list => list[below(list.length)]

const kinds = {
  look: 'a b i font nobr big code em s small strike strong tt u span p div li ul h1 h2 table tr td button address blockquote',
  table: 'table tbody thead tfoot tr td th caption colgroup col b a p div form input select option script style template font tr td table hr br span',
  menu: 'select option optgroup hr input button textarea div p b span table tr td template script datalist keygen a svg img select option optgroup',
  drawn: 'svg math mi mo mn ms mtext annotation-xml desc title noscript g path p div b span table tr td font mglyph malignmark script style a br ul li mi svg math',
  page: 'html head body title meta link base style noscript template script frameset frame noframes p div br b table form ul li dl dt dd pre listing textarea',
  all: 'a abbr address applet area article b base big blockquote body br button caption center code col colgroup dd details dialog div dl dt em embed fieldset figcaption figure font footer form frame frameset h1 h2 h3 h6 head header hr html i iframe image img input keygen li link listing main marquee math menu meta nav nobr noembed noframes noscript object ol optgroup option p param plaintext pre ruby rb rt rtc rp s script section select small source span strike strong style sub sup svg table tbody td template textarea tfoot th thead title tr track tt u ul var wbr xmp mi mtext desc'
}
for (const name in kinds) kinds[name] = kinds[name].split(' ')
const attributes = [' class=x', ' id="a b"', ' type=hidden', ' type=text', ' color=red', ' encoding="text/html"', ' encoding=application/xhtml+xml', ' a=1 a=2', ' x', ' x=', ' x="&amp;&lt"', ' x=&ampy', ' =x', ' "', " x='<b>'", '/ x', ' x/y', '  size=1 ']
const texts = ['x', 'y ', ' ', '\n', ' z', 'a b', '&amp;', '&lt', '&notit;', '&#x41;', '1 < 2', '< ', '</ >', '</>', '<!-- c -->', '<!-->', '<!--a--!>', '<!--a', '<![CDATA[x]]>', '<![CDATA[ ]]>', '<?a b?>', '<!x>', '&nbsp;', '\n\n', '-->', '<!doctype html>', '<', '&', '\r\n', '<!--a-- >b-->']
const ends = ['<', '</', '<a', '<a x', '<!', '<!-', '<!--', '&am', '</p', '<!--x-', '<!--x--', '<!--x--!', '<?', '<?a', '<!doctype']
const contexts = ['-', '-', '-', '-', '-', 'div', 'table', 'tr', 'td', 'tbody', 'select', 'svg svg', 'svg path', 'svg desc', 'svg foreignObject', 'math math', 'math mi', 'math annotation-xml', 'template', 'caption', 'colgroup', 'html', 'body', 'head', 'frameset', 'option', 'p', 'a', 'form', 'button', 'pre', 'noscript', 'textarea', 'title', 'script', 'style', 'plaintext']

function made_up() {
  const names = Object.keys(kinds)
  const kind = pick(names)
  const tags = below(4) ? kinds[kind] : kinds[pick(names)]
  const seen = []
  let out = ''
  for (let n = 2 + below(below(3) ? 9 : 22); n > 0; n--) {
    const what = below(10)
    if (what < 5) {
      const tag = pick(tags)
      seen.push(tag)
      out += '<' + (below(20) ? tag : tag.toUpperCase()) + (below(6) ? '' : pick(attributes)) + (below(12) ? '' : '/') + '>'
    } else if (what < 8) {
      out += '</' + (below(3) && seen.length ? pick(seen) : pick(tags)) + (below(20) ? '' : ' x') + '>'
    } else {
      out += pick(texts)
    }
  }
  return out + (below(20) ? '' : pick(ends))
}

function in_page(list) {
  const names = { 'http://www.w3.org/2000/svg': 'svg', 'http://www.w3.org/1998/Math/MathML': 'math' }
  const quoted = JSON.stringify
  const all = nodes => [...nodes].map(tree).join(' ')
  function tree(node) {
    if (node.nodeType == 3) return quoted(node.data)
    if (node.nodeType == 8) return '!' + quoted(node.data)
    if (node.nodeType == 7) return '?' + quoted(node.target) + ' ' + quoted(node.data)
    if (node.nodeType == 10) return '%' + node.name + ' ' + quoted(node.publicId) + ' ' + quoted(node.systemId)
    const space = names[node.namespaceURI]
    const attrs = [...node.attributes].map(a => a.name + '=' + quoted(a.value)).join(' ')
    const held = !space && node.localName == 'template' ? '{' + all(node.content.childNodes) + '}' : ''
    return (space ? space + ':' : '') + node.localName + (attrs ? '[' + attrs + ']' : '') + held + (node.childNodes.length ? '(' + all(node.childNodes) + ')' : '')
  }
  return list.map(([context, text]) => {
    if (context == '-') return all(new DOMParser().parseFromString(text, 'text/html').childNodes)
    const [space, name] = context.split(' ')
    const uri = Object.keys(names).find(key => names[key] == space)
    const node = name ? document.createElementNS(uri, name) : document.createElement(context)
    node.innerHTML = text
    return all((node.content && !name && context == 'template' ? node.content : node).childNodes)
  })
}

// The texts of html5lib-tests, but for those of whole pages that ask for scripts.
function from_dat(text) {
  const out = []
  for (const part of ('\n' + text).split('\n#data\n').slice(1)) {
    const [data, more] = [part.slice(0, part.indexOf('\n#errors')), part.slice(part.indexOf('\n#errors'))]
    const context = (/\n#document-fragment\n(.*)/.exec(more) || [0, '-'])[1]
    if (context != '-' || !more.includes('\n#script-on')) out.push([context, data])
  }
  return out
}

async function main() {
  let [first, ...rest] = process.argv.slice(2)
  let list = [], out = first
  if (first == '--random') {
    state = Number(rest[0]) * 7919
    list = Array.from({ length: Number(rest[1]) }, () => {
      const context = pick(contexts), text = made_up()
      return [context, context == '-' && below(3) ? '<!DOCTYPE html>' + text : text]
    })
    out = ''
  } else if (first == '--cases') {
    out = rest[0]
    list = rest.slice(1).flatMap(file => from_dat(fs.readFileSync(file, 'utf8')))
  } else {
    list = fs.readFileSync(first, 'utf8').split('\n').filter(line => line && line.slice(0, 2) != '= ' && line[0] != '#').map(line => [line.split('\t')[0], JSON.parse(line.slice(line.indexOf('\t') + 1))])
  }
  const browser = await chromium.launch()
  const page = await browser.newPage()
  await page.goto('about:blank')
  await page.setContent('<!DOCTYPE html>')
  const trees = await page.evaluate(in_page, list)
  await browser.close()
  const lines = list.map(([context, text], i) => context + '\t' + JSON.stringify(text) + '\n= ' + trees[i] + '\n').join('')
  out ? fs.writeFileSync(out, lines) : process.stdout.write(lines)
}
main()
