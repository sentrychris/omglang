// When parameters are worked out, what `arguments` is among them, names under computed keys, and
// digits with _ between them
function t(n, f) { let r; try { r = f(); } catch (e) { r = e.name; } console.log(n, typeof r == 'string' ? r : JSON.stringify(r)); }
t('arguments', () => { function f(a = arguments[1], b) { return [a, b]; } return f(undefined, 3); });
t('length', () => { function f(a = arguments.length) { return a; } return [f(), f(undefined, 1)]; });
t('named', () => { function f(arguments, b = arguments) { return b; } return f(4); });
t('arrow', () => { function f(a, b = () => arguments[0]) { return b(); } return f(6); });
t('order', () => { const l = []; function* g(a = l.push('p')) { l.push('b'); } const i = g(); l.push('c'); i.next(); return l; });
t('throws', () => { function* g({ a }) { } g(); });
t('later', () => { function* g(a) { a.b.c; } g(); return 'nothing yet'; });
t('async', () => { async function* g({ a }) { } g(); return 'no'; });
t('ways', () => { function* g(a = 1, ...r) { const got = yield a; yield [got, r]; return 5; } const i = g(undefined, 2, 3); return [i.next('lost'), i.next('kept'), i.next(), i.next()]; });
t('return first', () => { const l = []; function* g(a = 1) { try { l.push('in'); yield; } finally { l.push('out'); } } const i = g(); l.push(i.return(8)); l.push(i.next()); return l; });
t('throw first', () => { function* g(a = 1) { yield 1; } const i = g(); try { i.throw(new RangeError); } catch (e) { return [e.name, i.next()]; } });
t('method', () => { const o = { k: 3, *g(a = this.k) { yield a; yield this.k; } }; return [...o.g()]; });
t('prototype', () => { function* g(a = 1) { } const i = g(); return [i instanceof g, Object.getPrototypeOf(i) === g.prototype]; });
t('spread', () => { function* g([a, b] = [1, 2], { c = b } = {}) { yield* [a, b, c]; } return [[...g()], [...g([5, 6], { c: 7 })]]; });
(async () => {
    const l = []; async function* g(a = l.push('p')) { l.push('b'); yield a; } const i = g(); l.push('c'); for await (const x of i) l.push(x); t('for await', () => l);
    try { for await (const x of (async function* ({ a }) { })()) ; } catch (e) { t('refused', () => e.name); }
})();
const s = Symbol('q'), n = 'k';
t('names', () => { const o = { [s]() { }, [n + 1]() { }, [n + 2]: () => { }, [n + 3]: function () { }, [n + 4]: class { }, [n + 5]: function own() { }, [s + '' ? s : s]: class { static name = 'mine'; }, async [n + 6]() { }, *[n + 7]() { } };
    return Object.keys(o).map((k) => o[k].name).concat(o[s].name); });
t('names of classes', () => { class C { static [n] = () => { }; static [s] = class { }; [n + 1]() { } static [n + 2]() { } } return [C[n].name, C[s].name, C.prototype.k1.name, C.k2.name]; });
t('separators', () => [1_000, 0.10_1e2, 0x1_0, 1_0.5_0, 1e1_0, 0b1_1, 1_0n + '']);
for (const wrong of ['1__0', '1_', '0_1', '1._0', '1e_1', '0x_1', '3in [1]', '08_1']) t(wrong, () => (0, eval)(wrong));
t('flags', () => (0, eval)('/x/\u00a0.source'));
