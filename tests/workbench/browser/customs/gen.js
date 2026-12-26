// gen.js SEED: a page that does things at random with elements of its own, and tells what they hear
let s = (+process.argv[2] * 2654435761) >>> 0;
const rnd = n => { s ^= s << 13; s >>>= 0; s ^= s >>> 17; s ^= s << 5; s >>>= 0; return (s >>> 3) % n; };
for (let i = 0; i < 8; i++) rnd(2);
const pick = a => a[rnd(a.length)];
const names = ["x-a", "x-b", "x-c", "x-late", "x-never"];
let ids = 0;
const markup = d => { let t = ""; for (let i = rnd(3) + 1; i--;) { const k = rnd(10); const id = "n" + ids++;
  if (k < 5) t += `<${pick(names)} id=${id}${rnd(3) ? "" : " a=" + rnd(5)}>${d ? markup(d - 1) : ""}</>`; else if (k < 7) t += `<div id=${id}>${d ? markup(d - 1) : "t"}</div>`; else if (k == 7) t += `<p is=x-p id=${id}>q</p>`; else if (k == 8) t += `<template><x-a id=${id}></x-a></template>`; else t += "text"; }
  return t.replace(/<(x-[a-z]+)([^>]*)>((?:(?!<x-|<\/>).)*)<\/>/g, "<$1$2>$3</$1>"); };
const fix = t => { let u; do { u = t; t = t.replace(/<(x-[a-z]+)([^>]*)>((?:(?!<x-[a-z]+[^>]*>(?:(?!<\/x-).)*<\/>|<\/>).)*?)<\/>/, "<$1$2>$3</$1>"); } while (u != t); return t.replace(/<\/>/g, ""); };
const el = () => `el(${rnd(1000)})`, any = () => `any(${rnd(1000)})`, kid = p => `kid(${p},${rnd(20)})`;
const html = () => JSON.stringify(fix(markup(rnd(3))));
const op = () => { const e = el(); switch (rnd(24)) {
  case 0: return `${e}.append(${any()})`; case 1: return `${e}.prepend(${any()}, ${any()})`;
  case 2: return `${e}.remove()`; case 3: return `${e}.innerHTML = ${html()}`; case 4: return `${e}.outerHTML = ${html()}`;
  case 5: return `${e}.insertAdjacentHTML("${pick(["beforebegin", "afterbegin", "beforeend", "afterend"])}", ${html()})`;
  case 6: return `${e}.setAttribute("${pick(["a", "b", "id2"])}", "${rnd(4)}")`; case 7: return `${e}.removeAttribute("a")`;
  case 8: return `${e}.toggleAttribute("a")`; case 9: return `${e}.replaceWith(${any()}, "t")`;
  case 10: return `${e}.replaceChildren(${any()})`; case 11: return `${e}.before(${e}.cloneNode(true))`;
  case 12: return `keep.push(${e}.cloneNode(true))`; case 13: return `(e => e.moveBefore(${any()}, ${kid("e")}))(${e})`;
  case 14: return `(e => e.insertBefore(${any()}, ${kid("e")}))(${e})`; case 15: return `keep.push(document.createElement("${pick(names)}"))`;
  case 16: return `keep.push(document.createElement("p", {is: "x-p"}))`; case 17: return `late()`;
  case 18: return `document.adoptNode(${e})`; case 19: return `other.body.append(${e})`;
  case 20: return `customElements.upgrade(${any()})`; case 21: return `keep.push(document.importNode(${any()}, true))`;
  case 22: return `${e}.textContent = "z"`; case 23: return `(t => t && ${e}.append(t.content.cloneNode(true)))(box.querySelector("template"))`; } };
let small = () => pick(["this.setAttribute('b', ++n)", "this.remove()", "this.parentNode?.append(this)", "this.nextSibling?.remove()", "this.firstChild?.remove()", "this.append('w')", "this.before('v')", "this.innerHTML = '<x-c></x-c>'", "this.after(document.createElement('x-c'))", "this.parentNode?.prepend(this.nextSibling || 'u')", "this.removeAttribute('a')", "throw new Error('e')", "customElements.upgrade(box)", "Promise.resolve().then(() => log('micro'))"]);
const extra = () => rnd(3) ? "" : `if (n++ < 12) ${small()};`;
const cls = (name, base, move) => `class extends ${base} { constructor() { super(); this.no = ++made; log("make", this); }
 static observedAttributes = ["a", "b"];
 connectedCallback() { log("in", this); ${extra()} } disconnectedCallback() { log("out", this); ${extra()} }
 ${move ? `connectedMoveCallback() { log("move", this); ${extra()} }` : ""} adoptedCallback(f, t) { log("adopt" + (f === document) + (t === document), this); ${extra()} }
 attributeChangedCallback(k, o, v) { log("attr " + k + " " + o + " " + v, this); ${extra()} } }`;
let out = `<!DOCTYPE html><body><div id=box>${fix(markup(2))}</div><script>
let n = 0, made = 0, line = []; const keep = [], other = document.implementation.createHTMLDocument("");
const log = (w, e) => line.push(w + (e ? " " + e.localName + (e.no || "?") + "#" + e.id + (e.isConnected ? "+" : "-") + (e.ownerDocument === document ? "" : "o") : ""));
onerror = (m, f, l, c, e) => { log("ERR " + (e && e.message)); return true; };
const box = document.getElementById("box");
const el = i => { const a = [box, ...box.querySelectorAll("*"), ...keep.filter(k => k.nodeType == 1)]; return a[i % a.length] === box && i % 3 ? a[a.length - 1] : a[i % a.length]; };
const any = i => { const a = [...box.querySelectorAll("*"), ...keep, ...other.body.childNodes]; return a.length ? a[i % a.length] : "none"; };
const kid = (e, i) => e.childNodes[i] || null;
customElements.define("x-a", ${cls("x-a", "HTMLElement", 0)});
customElements.define("x-b", ${cls("x-b", "HTMLElement", 1)});
customElements.define("x-c", class extends HTMLElement { constructor() { super(); this.no = ++made; } connectedCallback() { log("in", this); } disconnectedCallback() { log("out", this); } });
customElements.define("x-p", ${cls("x-p", "HTMLParagraphElement", 0)}, {extends: "p"});
const late = () => customElements.get("x-late") || customElements.define("x-late", ${cls("x-late", "HTMLElement", 1)});
console.log("start: " + line.join(", ")); line = [];
const step = (t, f) => { try { const r = f(); if (r && r.nodeType && !r.isConnected && !keep.includes(r) && keep.length < 8) keep.push(r); } catch (e) { log("! " + e.name + " " + e.message); } console.log(t.slice(0, 60) + " " + [box, ...box.querySelectorAll("*"), ...keep].map(k => k.ownerDocument === document ? 0 : 1).join("") + ": " + line.join(", ") + " | " + box.outerHTML.length); line = []; };
if (!Element.prototype.moveBefore) Element.prototype.moveBefore = function () {};
`;
for (let i = 0; i < 25; i++) { const o = op(); out += `step(${JSON.stringify(o)}, () => ${o.startsWith("late") ? "{ late(); }" : o});\n`; }
out += `console.log(box.outerHTML); setTimeout(() => console.log("late: " + line.join(", ")), 50);\n</script>`;
console.log(out);
