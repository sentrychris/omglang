// Drawings on a <canvas> made up at random: a list of statements, in which `x` is a
// context, `w` x `h` large, and `pic` another canvas with something on it. Used by
// sketches.html and by tests/browser/sketches.js.
'use strict'

function sketcher(seed) {
  let state = seed * 7919 + 17
  const random = () => {
    // mulberry32
    state = state + 0x6D2B79F5 | 0
    let t = Math.imul(state ^ state >>> 15, 1 | state)
    t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t
    return ((t ^ t >>> 14) >>> 0) / 4294967296
  }
  const w = 80, h = 60
  const whole = (a, b) => a + Math.floor(random() * (b - a + 1))
  const part = (a, b) => Math.round((a + random() * (b - a)) * 100) / 100
  const one = list => list[Math.floor(random() * list.length)]
  const at = () => random() < .5 ? `${whole(-10, w + 10)}, ${whole(-10, h + 10)}` : `${part(-10, w + 10)}, ${part(-10, h + 10)}`
  const inside = () => `${whole(0, w)}, ${whole(0, h)}`
  const color = () => random() < .5 ? `'#${whole(0, 0xffffff).toString(16).padStart(6, '0')}'`
    : `'rgba(${whole(0, 255)}, ${whole(0, 255)}, ${whole(0, 255)}, ${part(0.1, 1)})'`
  const angle = () => part(-7, 7)
  const ways = ['source-over', 'source-in', 'source-out', 'source-atop', 'destination-over', 'destination-in', 'destination-out',
    'destination-atop', 'lighter', 'copy', 'xor', 'multiply', 'screen', 'overlay', 'darken', 'lighten', 'color-dodge', 'color-burn',
    'hard-light', 'soft-light', 'difference', 'exclusion', 'hue', 'saturation', 'color', 'luminosity']

  const stops = () => {
    let out = ''
    for (let i = whole(1, 4); i > 0; i--) out += `; g.addColorStop(${one([0, 1, .5, part(0, 1)])}, ${color()})`
    return out
  }
  const paint = kinds => {
    const which = one(['fillStyle', 'strokeStyle'])
    const kind = one(kinds)
    if (kind == 'color') return `x.${which} = ${color()}`
    if (kind == 'linear') return `{ const g = x.createLinearGradient(${inside()}, ${inside()})${stops()}; x.${which} = g }`
    if (kind == 'radial') return `{ const g = x.createRadialGradient(${inside()}, ${one([0, whole(0, 20)])}, ${inside()}, ${whole(5, 50)})${stops()}; x.${which} = g }`
    if (kind == 'conic') return `{ const g = x.createConicGradient(${angle()}, ${inside()})${stops()}; x.${which} = g }`
    return `x.${which} = x.createPattern(pic, '${one(['repeat', 'repeat-x', 'repeat-y', 'no-repeat'])}')`
  }
  const step = () => one([
    () => `x.moveTo(${at()})`, () => `x.lineTo(${at()})`, () => `x.lineTo(${at()})`, () => `x.quadraticCurveTo(${at()}, ${at()})`,
    () => `x.bezierCurveTo(${at()}, ${at()}, ${at()})`, () => `x.arc(${at()}, ${part(0, 30)}, ${angle()}, ${angle()}, ${random() < .5})`,
    () => `x.arcTo(${at()}, ${at()}, ${part(0, 20)})`, () => `x.rect(${at()}, ${whole(-30, 40)}, ${whole(-30, 40)})`,
    () => `x.ellipse(${at()}, ${part(1, 30)}, ${part(1, 30)}, ${angle()}, ${angle()}, ${angle()}, ${random() < .5})`,
    () => `x.roundRect(${at()}, ${whole(5, 50)}, ${whole(5, 50)}, [${whole(0, 12)}, ${whole(0, 25)}])`, () => `x.closePath()`
  ])()
  // No closePath() behind a lineTo() that began the path: Chromium has forgotten the point then,
  // and by the standard the path goes on from it.
  const push = (out, more) => { if (more != 'x.closePath()' || out.length > 2) out.push(more) }
  const path = () => {
    const out = ['x.beginPath()']
    for (let i = whole(1, 5); i > 0; i--) push(out, step())
    // Nor a single point, which is filled in Chromium as if nothing had been said at all.
    if (out.length < 3) out.push(`x.lineTo(${at()})`, `x.lineTo(${at()})`)
    return out
  }
  const fill = () => random() < .3 ? `x.fillRect(${at()}, ${whole(-40, 60)}, ${whole(-40, 60)})` : [...path(), `x.fill(${one(['', "'evenodd'"])})`]
  const stroke = () => random() < .2 ? `x.strokeRect(${at()}, ${whole(-40, 60)}, ${whole(-40, 60)})` : [...path(), 'x.stroke()']
  const pen = () => one([
    () => `x.lineWidth = ${one([2, 3, 5, part(1.2, 12)])}`, () => `x.lineCap = '${one(['butt', 'round', 'square'])}'`,
    () => `x.lineJoin = '${one(['miter', 'round', 'bevel'])}'`, () => `x.miterLimit = ${one([1, 2, 10])}`
  ])()
  // Dashes only along straight lines: Chromium measures curves a little short, and its dashes
  // slip along them by up to a pixel.
  const dash = () => random() < .6 ? `x.setLineDash([${one(['', '4', '6, 3', '1, 5, 8', `${part(1, 9)}, ${part(1, 9)}`])}])` : `x.lineDashOffset = ${part(-9, 9)}`
  const lines = () => {
    // (and never begins with a point alone: a rectangle after it is lost in Chromium)
    const out = ['x.beginPath()', `x.moveTo(${at()})`, `x.lineTo(${at()})`]
    for (let i = whole(0, 5); i > 0; i--) push(out, one([() => `x.moveTo(${at()})`, () => `x.lineTo(${at()})`, () => `x.lineTo(${at()})`, () => `x.rect(${at()}, ${whole(-30, 40)}, ${whole(-30, 40)})`, () => 'x.closePath()'])())
    return [...out, 'x.stroke()']
  }
  const turn = () => one([
    () => `x.translate(${part(-20, 20)}, ${part(-20, 20)})`, () => `x.rotate(${part(-3, 3)})`, () => `x.scale(${part(-2, 2)}, ${part(-2, 2)})`,
    () => `x.transform(${part(.5, 1.5)}, ${part(-.5, .5)}, ${part(-.5, .5)}, ${part(.5, 1.5)}, ${part(-9, 9)}, ${part(-9, 9)})`, () => 'x.resetTransform()'
  ])()
  const picture = () => {
    if (random() < .3) return `x.drawImage(pic, ${at()})`
    if (random() < .5) return `x.drawImage(pic, ${at()}, ${one([20, 40, whole(12, 70)])}, ${one([16, 32, whole(10, 60)])})`
    return `x.drawImage(pic, ${whole(0, 10)}, ${whole(0, 8)}, ${whole(3, 10)}, ${whole(3, 8)}, ${at()}, ${whole(-40, 40)}, ${whole(-40, 40)})`
  }
  const shadow = () => one([
    () => `x.shadowColor = ${color()}`, () => `x.shadowBlur = ${one([0, 0, 2, 5, whole(0, 20)])}`, () => `x.shadowOffsetX = ${whole(-12, 12)}`, () => `x.shadowOffsetY = ${whole(-12, 12)}`
  ])()

  // (Sketch is a font that who uses this has to have ready)
  const words = () => one([
    () => `x.font = '${one([10, 12, 14, 16, 20, 24, 40, part(8, 60)])}px Sketch'`, () => `x.textAlign = '${one(['start', 'end', 'left', 'right', 'center'])}'`,
    () => `x.textBaseline = '${one(['top', 'hanging', 'middle', 'alphabetic', 'ideographic', 'bottom'])}'`, () => `x.letterSpacing = '${whole(-2, 9)}px'`,
    ...Array(5).fill(() => `x.${random() < .8 ? 'fill' : 'stroke'}Text('${one(['Ag', 'Hello', 'AVATAR', 'fiddle, 12', 'Qwerty jpq'])}', ${at()}${random() < .2 ? `, ${whole(10, 60)}` : ''})`)
  ])()

  const KINDS = {
    fills: () => one([() => paint(['color']), fill, fill, fill])(),
    strokes: () => one([() => paint(['color']), pen, pen, stroke, stroke])(),
    // Chromium has a quicker way for lines of up to one pixel, which looks a little different.
    thin: () => one([() => paint(['color']), () => `x.lineWidth = ${one([1, 1, part(.3, 1)])}`, stroke, stroke])(),
    dashes: () => one([() => paint(['color']), pen, dash, dash, lines, lines])(),
    turns: () => one([() => paint(['color']), turn, turn, pen, stroke, fill, fill])(),
    colours: () => one([() => paint(['linear', 'radial', 'conic', 'tiles']), () => paint(['linear', 'radial', 'conic', 'tiles']), turn, fill, fill, stroke])(),
    ways: () => one([() => paint(['color', 'linear']), () => `x.globalCompositeOperation = '${one(ways)}'`, () => `x.globalAlpha = ${part(.2, 1)}`, fill, fill, picture])(),
    pictures: () => one([picture, picture, turn, () => `x.imageSmoothingEnabled = ${random() < .7}`, () => `x.globalAlpha = ${part(.2, 1)}`])(),
    clips: () => one([() => paint(['color']), fill, () => [...path(), `x.clip(${one(['', "'evenodd'"])})`], () => `x.clearRect(${at()}, ${whole(5, 40)}, ${whole(5, 40)})`, 'save', 'restore', turn, picture].map(f => f == 'save' ? () => 'x.save()' : f == 'restore' ? () => 'x.restore()' : f))(),
    words: () => one([() => paint(['color', 'linear']), words, words, words, words, words, turn])(),
    shadows: () => one([() => paint(['color', 'linear']), shadow, shadow, shadow, fill, stroke, picture])()
  }
  return {
    w, h, kinds: Object.keys(KINDS),
    make(kind) {
      const out = ['x.fillStyle = ' + color(), `x.fillRect(${inside()}, ${whole(20, 70)}, ${whole(15, 50)})`]
      if (kind != 'thin') out.push('x.lineWidth = 2')
      for (let i = whole(3, 14); i > 0; i--) out.push(KINDS[kind]())
      return out.flat()
    }
  }
}

// What `pic` shows: something with edges, soft colours and holes, 20 x 16 pixels.
function sketched_picture() {
  const pic = document.createElement('canvas')
  pic.width = 20
  pic.height = 16
  const p = pic.getContext('2d'), data = p.createImageData(20, 16)
  for (let i = 0; i < 320; i++) {
    const x = i % 20, y = i / 20 | 0
    data.data.set([x * 12, y * 16, (x ^ y) * 16 & 255, x > 14 && y > 9 ? 0 : x < 6 ? 160 : 255], i * 4)
  }
  p.putImageData(data, 0, 0)
  return pic
}
function sketch(statements, w, h, pic) {
  const canvas = document.createElement('canvas')
  canvas.width = w
  canvas.height = h
  const x = canvas.getContext('2d', {willReadFrequently: true})
  for (const statement of statements) new Function('x', 'pic', 'w', 'h', statement)(x, pic, w, h)
  return x.getImageData(0, 0, w, h).data
}

// The average red, green, blue and alpha (the colours multiplied by it) of each 10 x 10 pixels.
function boxed(data, w, h) {
  const out = []
  for (let y = 0; y < h; y += 10) for (let x = 0; x < w; x += 10) {
    const sum = [0, 0, 0, 0]
    for (let i = 0; i < 100; i++) {
      const at = ((y + (i / 10 | 0)) * w + x + i % 10) * 4, a = data[at + 3]
      for (let k = 0; k < 3; k++) sum[k] += data[at + k] * a / 255
      sum[3] += a
    }
    for (const v of sum) out.push(Math.round(v / 100))
  }
  return out
}
