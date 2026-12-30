const L = (...a) => console.log(...a);
const tick = (n, name) => { let p = Promise.resolve(); for (let i = 1; i <= n; i++) p = p.then(() => L('   tick', name, i)); };
const go = (name, f, next) => { L('==', name); tick(6, ''); f(); setTimeout(next, 5); };
const th = { then(r) { L('then called'); r(1); } };
const cases = {
  'for await gen throws': () => { (async () => { for await (const x of (async function* () { throw 5; })()) { } })().then(0, x => L('A', x)); },
  'for await gen throws in try': () => { (async () => { try { for await (const x of (async function* () { throw 5; })()) { } } catch (e) { L('c', e); } })().then(x => L('A', x)); },
  'for await gen throws second': () => { (async () => { for await (const x of (async function* () { yield 1; throw 5; })()) { L(x); } })().then(0, x => L('A', x)); },
  'await rejected': () => { (async () => { await Promise.reject(1); })().then(0, x => L('A', x)); },
  'for await own': () => { (async () => { for await (const x of { [Symbol.asyncIterator]() { return { next() { return Promise.reject(5); } }; } }) { } })().then(0, x => L('A', x)); },
  'for await own throws': () => { (async () => { for await (const x of { [Symbol.asyncIterator]() { return { next() { throw 5; } }; } }) { } })().then(0, x => L('A', x)); },
  'for await own return': () => { (async () => { for await (const x of { [Symbol.asyncIterator]() { return { next() { return { value: 1, done: false }; }, return() { L('r'); return Promise.resolve({}); } }; } }) { break; } })().then(x => L('A', x)); },
  'for await own no object': () => { (async () => { for await (const x of { [Symbol.asyncIterator]() { return { next() { return 5; } }; } }) { } })().then(0, x => L('A', x.name)); },
  'for await body throws': () => { (async () => { for await (const x of { [Symbol.asyncIterator]() { return { next() { return { value: 1, done: false }; }, return() { L('r'); throw 9; } }; } }) { throw 8; } })().then(0, x => L('A', x)); },
  'for await sync iterator closed': () => { (async () => { for await (const x of { [Symbol.iterator]() { return { next() { return { value: 1, done: false }; }, return() { L('r'); return {}; } }; } }) { break; } })().then(x => L('A', x)); },
  'yield* async throws': () => { const g = (async function* () { yield* (async function* () { throw 1; })(); })(); g.next().then(0, x => L('A', x)); },
  'yield* async throw()': () => { const g = (async function* () { yield* (async function* () { try { yield 1; } catch (e) { L('in', e); yield 2; } })(); })(); g.next(); g.throw(5).then(x => L('A', x.value, x.done)); },
  'yield* async return()': () => { const g = (async function* () { yield* (async function* () { try { yield 1; } finally { L('f'); } })(); })(); g.next(); g.return(5).then(x => L('A', x.value, x.done)); },

};
const names = Object.keys(cases); (function next() { const n = names.shift(); if (n) go(n, cases[n], next); })();
