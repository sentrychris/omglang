// A small amount of static evaluation: enough to know that `m` is a
// module, that `make_stack()` returns a dict with `push` and `pop`, and
// that `add5` is the closure `add(x)`. It never guesses: when it cannot
// tell, it says nothing.

import { DictExpr, Expr, Stmt, TypeRef, isBlock } from './ast';
import { ClassInfo, FileAnalysis, Field, Occurrence, Sym, Target, classifyFree } from './analysis';
import {
    BuiltinDoc, GlobalDoc, RawOpDoc, ValueType, builtin, raiser, rawOp, reservedGlobal
} from './builtins';

/** What the workspace has to provide: the file behind an import. */
export interface ModuleSource {
    moduleOf(sym: Sym): FileAnalysis | undefined;
    /** In raw mode: a name defined in another file of the same unit. */
    unitLookup(file: FileAnalysis, name: string): Sym | undefined;
}

export type Value =
    | { k: 'proc'; sym: Sym }
    | { k: 'module'; file: FileAnalysis }
    | { k: 'dict'; fields: Map<string, Field>; frozen: boolean; open: boolean }
    | { k: 'class'; info: ClassInfo }
    | { k: 'instance'; info: ClassInfo }
    | { k: 'type'; type: ValueType };

export type Resolved =
    | { k: 'sym'; sym: Sym }
    | { k: 'builtin'; doc: BuiltinDoc }
    | { k: 'raiser'; name: string; doc?: BuiltinDoc }
    | { k: 'reserved'; doc: GlobalDoc }
    | { k: 'raw'; name: string; doc?: RawOpDoc }
    | { k: 'field'; field: Field; frozen: boolean }
    | { k: 'missing-member'; container: Value; name: string };

const MAX_DEPTH = 10;

/** The kinds a type can name that say something about a value. */
const KIND_VALUES: Record<string, ValueType> = {
    None: 'none', Bool: 'bool', Int: 'int', Float: 'float', String: 'string', List: 'list', Dict: 'dict'
};

export class Inference {
    private readonly busy = new Set<Sym>();
    private readonly returnCache = new Map<Sym, Value | undefined>();

    constructor(private readonly src: ModuleSource) {}

    // ---- Names ----------------------------------------------------------

    resolveTarget(file: FileAnalysis, target: Target): Resolved | undefined {
        switch (target.t) {
            case 'sym':
                return { k: 'sym', sym: target.sym };
            case 'builtin': {
                const doc = builtin(target.name);
                return doc ? { k: 'builtin', doc } : undefined;
            }
            case 'raiser':
                return { k: 'raiser', name: target.name, doc: raiser(target.name) };
            case 'reserved': {
                const doc = reservedGlobal(target.name);
                return doc ? { k: 'reserved', doc } : undefined;
            }
            case 'raw': {
                const unit = this.src.unitLookup(file, target.name);
                if (unit) return { k: 'sym', sym: unit };
                return { k: 'raw', name: target.name, doc: rawOp(target.name) };
            }
            case 'key': {
                const pair = target.dict.pairs.find((p) => !p.spread && p.key.name === target.name);
                if (!pair || pair.spread) return undefined;
                return { k: 'field', field: { name: target.name, span: pair.key, value: pair.value, file }, frozen: false };
            }
            case 'member':
                return this.member(this.valueOf(file, target.obj, 0), target.name);
            case 'super_member':
                return this.superMember(target.cls, target.name, 0);
            case 'unresolved': {
                const unit = this.src.unitLookup(file, target.name);
                return unit ? { k: 'sym', sym: unit } : undefined;
            }
        }
    }

    resolve(file: FileAnalysis, occ: Occurrence): Resolved | undefined {
        return this.resolveTarget(file, occ.target);
    }

    parentOf(info: ClassInfo, depth: number): ClassInfo | undefined {
        if (depth > MAX_DEPTH || !info.node.parent) return undefined;
        const pv = this.valueOf(info.sym.file, info.node.parent, depth + 1);
        return pv && pv.k === 'class' ? pv.info : undefined;
    }

    superMember(cls: ClassInfo, name: string, depth: number): Resolved | undefined {
        const seen = new Set<ClassInfo>([cls]);
        let cur = this.parentOf(cls, depth);
        while (cur && !seen.has(cur)) {
            seen.add(cur);
            const m = cur.instMethods.get(name);
            if (m) return { k: 'sym', sym: m };
            cur = this.parentOf(cur, depth + 1);
        }
        return undefined;
    }

    instanceMethod(info: ClassInfo, name: string, depth: number): Sym | undefined {
        const seen = new Set<ClassInfo>();
        let cur: ClassInfo | undefined = info;
        while (cur && !seen.has(cur)) {
            seen.add(cur);
            const m = cur.instMethods.get(name);
            if (m) return m;
            cur = this.parentOf(cur, depth + 1);
        }
        return undefined;
    }

    classInit(info: ClassInfo, depth: number): { method?: Sym; unknownParent: boolean } {
        const seen = new Set<ClassInfo>();
        let cur: ClassInfo | undefined = info;
        while (cur && !seen.has(cur)) {
            seen.add(cur);
            const init = cur.instMethods.get('init');
            if (init) return { method: init, unknownParent: false };
            if (!cur.node.parent) return { unknownParent: false };
            const parent = this.parentOf(cur, depth + 1);
            if (!parent) return { unknownParent: true };
            cur = parent;
        }
        return { unknownParent: false };
    }

    staticMembers(info: ClassInfo, depth = 0): Map<string, Sym> {
        const out = new Map<string, Sym>();
        const seen = new Set<ClassInfo>();
        let cur: ClassInfo | undefined = info;
        while (cur && !seen.has(cur)) {
            seen.add(cur);
            for (const [k, sym] of cur.statics) {
                if (!out.has(k)) out.set(k, sym);
            }
            cur = this.parentOf(cur, depth + 1);
        }
        return out;
    }

    instanceMembers(info: ClassInfo, depth = 0): {
        methods: Map<string, Sym>;
        declaredFields: Map<string, Sym>;
        dynamicFields: Map<string, Field>;
    } {
        const methods = new Map<string, Sym>();
        const declaredFields = new Map<string, Sym>();
        const dynamicFields = new Map<string, Field>();
        const seen = new Set<ClassInfo>();
        let cur: ClassInfo | undefined = info;
        while (cur && !seen.has(cur)) {
            seen.add(cur);
            for (const [k, sym] of cur.instMethods) {
                if (!methods.has(k)) methods.set(k, sym);
            }
            for (const [k, sym] of cur.declaredFields) {
                if (!declaredFields.has(k) && !methods.has(k)) declaredFields.set(k, sym);
            }
            for (const [k, fld] of cur.instFields) {
                if (!declaredFields.has(k) && !methods.has(k) && !dynamicFields.has(k)) dynamicFields.set(k, fld);
            }
            cur = this.parentOf(cur, depth + 1);
        }
        return { methods, declaredFields, dynamicFields };
    }

    /** `value.name`: a module's export, a dict's entry, or a class/instance member. */
    member(container: Value | undefined, name: string): Resolved | undefined {
        if (!container) return undefined;
        if (container.k === 'module') {
            const sym = container.file.exports.get(name);
            if (sym) return { k: 'sym', sym };
            return { k: 'missing-member', container, name };
        }
        if (container.k === 'dict') {
            const field = container.fields.get(name);
            if (field) return { k: 'field', field, frozen: container.frozen };
            return container.open ? undefined : { k: 'missing-member', container, name };
        }
        if (container.k === 'class') {
            if (name.startsWith('__')) return undefined;
            const seen = new Set<ClassInfo>();
            let cur: ClassInfo | undefined = container.info;
            let unknownParent = false;
            while (cur && !seen.has(cur)) {
                seen.add(cur);
                const s = cur.statics.get(name);
                if (s) return { k: 'sym', sym: s };
                if (cur.node.parent) {
                    const p = this.parentOf(cur, 0);
                    if (!p) { unknownParent = true; break; }
                    cur = p;
                } else {
                    cur = undefined;
                }
            }
            return unknownParent ? undefined : { k: 'missing-member', container, name };
        }
        if (container.k === 'instance') {
            const seen = new Set<ClassInfo>();
            let cur: ClassInfo | undefined = container.info;
            while (cur && !seen.has(cur)) {
                seen.add(cur);
                if (name !== 'init') {
                    const m = cur.instMethods.get(name);
                    if (m) return { k: 'sym', sym: m };
                }
                const df = cur.declaredFields.get(name);
                if (df) return { k: 'sym', sym: df };
                const fld = cur.instFields.get(name);
                if (fld) return { k: 'field', field: fld, frozen: false };
                cur = this.parentOf(cur, 0);
            }
            return undefined;
        }
        return undefined;
    }

    /**
     * Resolve a dotted chain typed so far (`a.b.c`, `self.x`, `super.m`), for places where the
     * code around the cursor does not parse.
     */
    chain(file: FileAnalysis, names: string[], offset: number): { resolved?: Resolved; value?: Value } {
        if (names.length === 0) return {};
        let resolved: Resolved | undefined;
        let value: Value | undefined;
        let startIdx = 1;
        if (names[0] === 'self') {
            const sc = file.selfClassAt(offset);
            value = sc ? { k: 'instance', info: sc.cls } : undefined;
        } else if (names[0] === 'super') {
            const sc = file.selfClassAt(offset);
            if (!sc || !sc.allowSuper || names.length < 2) return {};
            resolved = this.superMember(sc.cls, names[1], 0);
            value = this.valueOfResolved(resolved);
            startIdx = 2;
        } else {
            resolved = this.resolveTarget(file, file.lookup(names[0], offset));
            value = this.valueOfResolved(resolved);
        }
        for (let i = startIdx; i < names.length; i++) {
            resolved = this.member(value, names[i]);
            value = this.valueOfResolved(resolved);
        }
        return { resolved, value };
    }

    // ---- Values ---------------------------------------------------------

    valueOfResolved(r: Resolved | undefined): Value | undefined {
        if (!r) return undefined;
        switch (r.k) {
            case 'sym':
                return this.valueOfSym(r.sym, 0);
            case 'field':
                return r.field.value ? this.valueOf(r.field.file, r.field.value, 0) : undefined;
            case 'reserved':
                return { k: 'type', type: r.doc.type };
            default:
                return undefined;
        }
    }

    valueOfSym(sym: Sym, depth: number): Value | undefined {
        if (depth > MAX_DEPTH || this.busy.has(sym)) return undefined;
        switch (sym.kind) {
            case 'proc':
            case 'method':
                return { k: 'proc', sym };
            case 'class':
                return sym.classInfo ? { k: 'class', info: sym.classInfo } : undefined;
            case 'field': {
                this.busy.add(sym);
                try {
                    return sym.init ? this.valueOf(sym.file, sym.init, depth + 1) : undefined;
                } finally {
                    this.busy.delete(sym);
                }
            }
            case 'import': {
                const file = this.src.moduleOf(sym);
                return file ? { k: 'module', file } : undefined;
            }
            case 'except':
                return { k: 'type', type: 'string' };
            case 'param':
                return this.valueOfType(sym.file, sym.typ, depth + 1);
            case 'loopvar': {
                if (!sym.iter) return undefined;
                this.busy.add(sym);
                try {
                    const typ = this.typeOf(sym.file, sym.iter);
                    const part = typ?.typ.parts.length === 1 ? typ.typ.parts[0] : undefined;
                    const items = part && part.kind === (sym.loopVarIndex === 1 ? 'Dict' : 'List') ? part.inner : undefined;
                    if (typ && items && sym.loopVarIndex !== 0) return this.valueOfType(typ.file, items, depth + 1);
                    const it = this.valueOf(sym.file, sym.iter, depth + 1);
                    if (sym.loopVarIndex === 0) {
                        if (it && it.k === 'dict') return { k: 'type', type: 'string' };
                        if (it && it.k === 'type' && (it.type === 'list' || it.type === 'string')) return { k: 'type', type: 'int' };
                        return undefined;
                    }
                    if (sym.loopVarIndex === undefined && it && it.k === 'dict') {
                        return { k: 'type', type: 'string' };
                    }
                    if (it && it.k === 'type' && it.type === 'string') return { k: 'type', type: 'string' };
                    if (sym.iter.type === 'range') return { k: 'type', type: 'int' };
                    if (sym.iter.type === 'list' && sym.iter.elems.length > 0 && !sym.iter.elems.some((x) => x.type === 'spread')) {
                        const kinds = sym.iter.elems.map((e) => this.valueOf(sym.file, e, depth + 1));
                        const first = kinds[0];
                        if (first && first.k === 'type' && kinds.every((v) => v && v.k === 'type' && v.type === first.type)) return first;
                        if (first && first.k === 'instance' && kinds.every((v) => v && v.k === 'instance' && v.info === first.info)) return first;
                    }
                    return undefined;
                } finally {
                    this.busy.delete(sym);
                }
            }
            case 'var': {
                this.busy.add(sym);
                try {
                    let v = sym.init ? this.valueOf(sym.file, sym.init, depth + 1) : undefined;
                    if (sym.fields && sym.fields.size > 0) {
                        if (v && v.k === 'dict') {
                            const fields = new Map(v.fields);
                            for (const [k, fld] of sym.fields) if (!fields.has(k)) fields.set(k, fld);
                            v = { k: 'dict', fields, frozen: v.frozen, open: v.open };
                        } else if (!v) {
                            v = { k: 'dict', fields: new Map(sym.fields), frozen: false, open: true };
                        }
                    }
                    // A variable that is assigned again later may hold anything.
                    if (v && (v.k === 'type' || v.k === 'proc') && sym.writes > 0) v = undefined;
                    return v ?? this.valueOfType(sym.file, sym.typ, depth + 1);
                } finally {
                    this.busy.delete(sym);
                }
            }
        }
    }

    /** What a type says about a value: the kind, or the class whose members it has. */
    private valueOfType(file: FileAnalysis, t: TypeRef | undefined, depth: number): Value | undefined {
        if (!t) return undefined;
        const parts = t.parts.length > 1 ? t.parts.filter((p) => p.kind !== 'None') : t.parts;
        if (parts.length !== 1) return undefined;
        const [part] = parts;
        if (part.cls) {
            const cls = this.valueOf(file, part.cls, depth + 1);
            return cls?.k === 'class' ? { k: 'instance', info: cls.info } : undefined;
        }
        if (part.optional || t.parts.length > 1 || !part.kind) return undefined;
        const type = KIND_VALUES[part.kind];
        return type ? { k: 'type', type } : undefined;
    }

    /** The type written for what a name holds or a call gives. */
    private typeOf(file: FileAnalysis, e: Expr): { file: FileAnalysis; typ: TypeRef } | undefined {
        if (e.type === 'id') {
            const t = file.idTargets.get(e);
            return t?.t === 'sym' && t.sym.typ ? { file: t.sym.file, typ: t.sym.typ } : undefined;
        }
        if (e.type !== 'call') return undefined;
        const callee = this.valueOf(file, e.callee, 1);
        const node = callee?.k === 'proc' ? callee.sym.node : undefined;
        if (callee?.k !== 'proc' || !node || !('result' in node) || !node.result) return undefined;
        return { file: callee.sym.file, typ: node.result };
    }

    valueOf(file: FileAnalysis, e: Expr, depth: number): Value | undefined {
        if (depth > MAX_DEPTH) return undefined;
        switch (e.type) {
            case 'num':
                return { k: 'type', type: e.float ? 'float' : 'int' };
            case 'str':
            case 'fstr':
                return { k: 'type', type: 'string' };
            case 'bool':
                return { k: 'type', type: 'bool' };
            case 'none':
                return { k: 'type', type: 'none' };
            case 'anon_func': {
                const info = file.procInfo(e);
                return info ? { k: 'proc', sym: info.sym } : undefined;
            }
            case 'list':
            case 'list_comp':
            case 'range':
                return { k: 'type', type: 'list' };
            case 'dict_comp':
                return { k: 'type', type: 'dict' };
            case 'spread':
                return this.valueOf(file, e.expr, depth + 1);
            case 'self': {
                const cls = file.selfClasses.get(e);
                return cls ? { k: 'instance', info: cls } : undefined;
            }
            case 'super_call': {
                const cls = file.superClasses.get(e);
                const r = cls ? this.superMember(cls, e.method.name, depth + 1) : undefined;
                return r && r.k === 'sym' ? this.returnOf(r.sym, depth + 1) : undefined;
            }
            case 'ternary': {
                const a = this.valueOf(file, e.then, depth + 1);
                const b = this.valueOf(file, e.otherwise, depth + 1);
                if (a && b && a.k !== 'dict' && sameShape(a, b)) return a;
                return undefined;
            }
            case 'coalesce': {
                const a = this.valueOf(file, e.left, depth + 1);
                if (a && !(a.k === 'type' && a.type === 'none')) return a;
                return this.valueOf(file, e.right, depth + 1);
            }
            case 'dict':
                return this.dictValue(file, e, false, depth);
            case 'id': {
                const t = file.idTargets.get(e);
                if (!t) return undefined;
                if (t.t === 'sym') return this.valueOfSym(t.sym, depth + 1);
                if (t.t === 'reserved') {
                    const g = reservedGlobal(t.name);
                    return g ? { k: 'type', type: g.type } : undefined;
                }
                if (t.t === 'unresolved' || t.t === 'raw') {
                    const unit = this.src.unitLookup(file, t.name);
                    return unit ? this.valueOfSym(unit, depth + 1) : undefined;
                }
                return undefined;
            }
            case 'dot': {
                const r = this.member(this.valueOf(file, e.obj, depth + 1), e.attr.name);
                if (!r) return undefined;
                if (r.k === 'sym') return this.valueOfSym(r.sym, depth + 1);
                if (r.k === 'field' && r.field.value) return this.valueOf(r.field.file, r.field.value, depth + 1);
                return undefined;
            }
            case 'index': {
                if (e.index.type === 'str') {
                    const r = this.member(this.valueOf(file, e.obj, depth + 1), e.index.value);
                    if (r && r.k === 'sym') return this.valueOfSym(r.sym, depth + 1);
                    if (r && r.k === 'field' && r.field.value) return this.valueOf(r.field.file, r.field.value, depth + 1);
                    return undefined;
                }
                const o = this.valueOf(file, e.obj, depth + 1);
                if (o && o.k === 'type' && o.type === 'string') return { k: 'type', type: 'string' };
                const typ = this.typeOf(file, e.obj);
                if (typ && typ.typ.parts.length === 1) return this.valueOfType(typ.file, typ.typ.parts[0].inner, depth + 1);
                return undefined;
            }
            case 'slice': {
                const o = this.valueOf(file, e.obj, depth + 1);
                if (o && o.k === 'type' && (o.type === 'string' || o.type === 'list')) return o;
                return undefined;
            }
            case 'unary': {
                if (e.op === 'not') return { k: 'type', type: 'bool' };
                if (e.op === 'bnot') return { k: 'type', type: 'int' };
                const o = this.valueOf(file, e.operand, depth + 1);
                return o && o.k === 'type' && (o.type === 'int' || o.type === 'float') ? o : undefined;
            }
            case 'bin':
                return this.binary(file, e.op, e.left, e.right, depth);
            case 'call': {
                if (e.callee.type === 'id') {
                    const t = file.idTargets.get(e.callee);
                    if (t && t.t === 'builtin') {
                        if (t.name === 'freeze' && e.args.length === 1) {
                            const inner = this.valueOf(file, e.args[0], depth + 1);
                            if (inner && inner.k === 'dict') return { ...inner, frozen: true };
                            return { k: 'type', type: 'frozen dict' };
                        }
                        const doc = builtin(t.name);
                        if (doc && doc.returnType && doc.returnType !== 'any' && doc.returnType !== 'never' && doc.returnType !== 'none') {
                            if (t.name === 'abs' && e.args.length === 1) {
                                const a = this.valueOf(file, e.args[0], depth + 1);
                                return a && a.k === 'type' && (a.type === 'int' || a.type === 'float') ? a : undefined;
                            }
                            if (doc.returnType === 'number') return undefined;
                            return { k: 'type', type: doc.returnType };
                        }
                        return undefined;
                    }
                }
                const callee = this.valueOf(file, e.callee, depth + 1);
                if (callee && callee.k === 'proc') return this.returnOf(callee.sym, depth + 1);
                if (callee && callee.k === 'class') return { k: 'instance', info: callee.info };
                if (callee && callee.k === 'instance') {
                    const m = this.instanceMethod(callee.info, '__call__', depth + 1);
                    if (m) return this.returnOf(m, depth + 1);
                }
                return undefined;
            }
        }
    }

    private dictValue(file: FileAnalysis, e: DictExpr, frozen: boolean, depth: number): Value {
        const fields = new Map<string, Field>();
        let open = false;
        for (const p of e.pairs) {
            if (p.spread) {
                const sv = this.valueOf(file, p.expr, depth + 1);
                if (sv && sv.k === 'dict') {
                    for (const [k, fld] of sv.fields) fields.set(k, fld);
                    if (sv.open) open = true;
                } else {
                    open = true;
                }
            } else {
                fields.set(p.key.name, { name: p.key.name, span: p.key, value: p.value, file });
            }
        }
        return { k: 'dict', fields, frozen, open };
    }

    private binary(file: FileAnalysis, op: string, l: Expr, r: Expr, depth: number): Value | undefined {
        switch (op) {
            case 'and': case 'or':
            case 'eq': case 'ne': case 'lt': case 'le': case 'gt': case 'ge':
            case 'in': case 'not_in': case 'is': case 'is_not':
                return { k: 'type', type: 'bool' };
            case 'div':
                return { k: 'type', type: 'float' };
            case 'band': case 'bor': case 'bxor': case 'shl': case 'shr':
                return { k: 'type', type: 'int' };
        }
        const a = this.valueOf(file, l, depth + 1);
        const b = this.valueOf(file, r, depth + 1);
        const ta = a && a.k === 'type' ? a.type : undefined;
        const tb = b && b.k === 'type' ? b.type : undefined;
        if (op === 'add') {
            if (ta === 'string' || tb === 'string') return { k: 'type', type: 'string' };
            if (ta === 'list' && tb === 'list') return { k: 'type', type: 'list' };
        }
        if (op === 'pow') {
            if ((ta === 'float' && (tb === 'int' || tb === 'float')) || (tb === 'float' && ta === 'int')) {
                return { k: 'type', type: 'float' };
            }
            if (ta === 'int' && tb === 'int') {
                if (r.type === 'unary' && r.op === 'neg') return { k: 'type', type: 'float' };
                return { k: 'type', type: 'int' };
            }
            return undefined;
        }
        if (ta === 'int' && tb === 'int') return { k: 'type', type: 'int' };
        if ((ta === 'float' && (tb === 'int' || tb === 'float')) || (tb === 'float' && ta === 'int')) {
            return { k: 'type', type: 'float' };
        }
        return undefined;
    }

    /** What a proc or method hands back, when every `return` that says anything agrees. */
    returnOf(sym: Sym, depth: number): Value | undefined {
        if (this.returnCache.has(sym)) return this.returnCache.get(sym);
        if (depth > MAX_DEPTH || this.busy.has(sym) || !sym.node || (sym.node.type !== 'func' && sym.node.type !== 'anon_func' && sym.node.type !== 'method')) return undefined;
        this.busy.add(sym);
        let result: Value | undefined;
        try {
            const returns: Expr[] = [];
            collectReturns(sym.node.body.stmts, returns);
            let agreed = true;
            for (const e of returns) {
                const v = this.valueOf(sym.file, e, depth + 1);
                if (!v) { agreed = false; continue; }
                if (!result) {
                    result = v;
                } else if (!sameShape(result, v)) {
                    agreed = false;
                }
            }
            // A proc that sometimes returns a plain value we could not
            // name is still worth describing when the rest is an object.
            if (!agreed && result && result.k === 'type') result = undefined;
            // A dict that is returned says more than `Dict` does.
            if (result?.k !== 'dict') result = this.valueOfType(sym.file, sym.node.result, depth + 1) ?? result;
        } finally {
            this.busy.delete(sym);
        }
        this.returnCache.set(sym, result);
        return result;
    }
}

function sameShape(a: Value, b: Value): boolean {
    if (a.k !== b.k) return false;
    if (a.k === 'type' && b.k === 'type') return a.type === b.type;
    if (a.k === 'proc' && b.k === 'proc') return a.sym === b.sym;
    if (a.k === 'module' && b.k === 'module') return a.file === b.file;
    if (a.k === 'class' && b.k === 'class') return a.info === b.info;
    if (a.k === 'instance' && b.k === 'instance') return a.info === b.info;
    return true;
}

function collectReturns(stmts: Stmt[], out: Expr[]): void {
    for (const s of stmts) {
        switch (s.type) {
            case 'return':
                out.push(s.expr);
                break;
            case 'if':
                collectReturns(s.then.stmts, out);
                for (let e = s.otherwise; e; ) {
                    if (isBlock(e)) { collectReturns(e.stmts, out); break; }
                    collectReturns(e.then.stmts, out);
                    e = e.otherwise;
                }
                break;
            case 'match':
                for (const arm of s.arms) collectReturns(arm.body.stmts, out);
                if (s.otherwise) collectReturns(s.otherwise.stmts, out);
                break;
            case 'loop':
            case 'for':
                collectReturns(s.body.stmts, out);
                break;
            case 'try':
                collectReturns(s.body.stmts, out);
                for (const h of s.handlers) collectReturns(h.body.stmts, out);
                if (s.finallyBody) collectReturns(s.finallyBody.stmts, out);
                break;
            default:
                break;
        }
    }
}

/** A short name for a value, for hovers: "int", "dict", "module", or a class name. */
export function describeValue(v: Value | undefined): string | undefined {
    if (!v) return undefined;
    switch (v.k) {
        case 'type':
            return v.type;
        case 'proc':
            return 'proc';
        case 'module':
            return 'module';
        case 'dict':
            return v.frozen ? 'frozen dict' : 'dict';
        case 'class':
            return 'class ' + v.info.sym.name;
        case 'instance':
            return v.info.sym.name;
    }
}

export { classifyFree };
