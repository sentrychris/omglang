// Scope analysis of one OMG file.
//
// The walk follows `compile_stmt` / `compile_expr` in src/compiler.omg
// step for step, because OMG's name rules are the compiler's: two levels
// (file and proc), no block scope, a closure sees only what the proc
// around it had declared above, and a call to a builtin name is always
// the builtin. What the compiler rejects is reported here as an error in
// the compiler's words; what compiles but will fail when it runs is a
// warning.

import {
    AnonFuncExpr, CallExpr, ClassField, ClassMethod, ClassStmt, DestrPattern, DictCompExpr, DictExpr,
    Expr, ForTarget, FuncStmt, IdExpr, ListCompExpr, Name, SelfExpr, Span, Stmt, SuperCallExpr, TypeRef,
    Arity, arityOf, arityText, isBlock, isDestrPattern, takes
} from './ast';
import { builtin, isBuiltin, isInternalRaiser, raiser, rawOp, reservedGlobal } from './builtins';
import { FOREIGN_WORDS, TYPE_OTHER_NAMES } from './language';
import { Comment, FStrPart, isKeyword, LexResult, SyntaxIssue, Token, tokenize } from './lexer';
import { parse } from './parser';

export type SymKind = 'proc' | 'var' | 'param' | 'import' | 'loopvar' | 'except' | 'class' | 'method' | 'field';

export interface Ref extends Span {
    write: boolean;
    decl: boolean;
}

export interface Field {
    name: string;
    /** Where the key is written. */
    span: Span;
    value?: Expr;
    file: FileAnalysis;
}

export interface Sym {
    name: string;
    kind: SymKind;
    /** Declared at file level: visible everywhere in the file. */
    global: boolean;
    /** Span of the name where it is declared. */
    start: number;
    end: number;
    /** Span of the declaring statement. */
    declStart: number;
    declEnd: number;
    file: FileAnalysis;
    /** The proc or class this belongs to. */
    owner?: Sym;
    node?: Stmt | AnonFuncExpr | ListCompExpr | DictCompExpr | ClassMethod | ClassField;
    params?: Name[];
    /** The type written behind a variable or a parameter. */
    typ?: TypeRef;
    init?: Expr;
    /** For a loop variable: what it walks. */
    iter?: Expr;
    /** For a 2-var `for a, b in iter` loop: 0 for `a`, 1 for `b`. */
    loopVarIndex?: 0 | 1;
    importPath?: string;
    doc?: string;
    refs: Ref[];
    reads: number;
    writes: number;
    /** Keys set with `name.key := value` after the declaration. */
    fields?: Map<string, Field>;
    /** True for `static alloc` / `static proc` class members. */
    isStatic?: boolean;
    /** For a `class` symbol: its fields, methods and parent expression. */
    classInfo?: ClassInfo;
    /** A top-level statement of the file itself, so an importer can see it. */
    exported: boolean;
}

export interface ClassInfo {
    sym: Sym;
    node: ClassStmt;
    /** Static fields and static methods declared on this class. */
    statics: Map<string, Sym>;
    /** Instance fields declared with `alloc` in the class body. */
    declaredFields: Map<string, Sym>;
    /** Instance fields (declared or assigned via `self.name := ...`). */
    instFields: Map<string, Field>;
    /** Instance methods declared with `proc` in the class body. */
    instMethods: Map<string, Sym>;
}

export type Target =
    | { t: 'sym'; sym: Sym }
    | { t: 'builtin'; name: string }
    | { t: 'raiser'; name: string }
    | { t: 'reserved'; name: string }
    | { t: 'raw'; name: string }
    | { t: 'member'; obj: Expr; name: string }
    | { t: 'super_member'; cls: ClassInfo; name: string }
    | { t: 'key'; dict: DictExpr; name: string }
    | { t: 'unresolved'; name: string };

export interface Occurrence extends Span {
    target: Target;
    /** The name is being called. */
    call: boolean;
    decl: boolean;
    write: boolean;
}

export type Severity = 'error' | 'warning' | 'hint';

export interface Diag extends Span {
    severity: Severity;
    message: string;
    code: string;
    /** Greyed out rather than underlined. */
    unnecessary?: boolean;
    related?: { span: Span; message: string }[];
}

export interface ProcInfo {
    sym: Sym;
    node: FuncStmt | AnonFuncExpr | ClassMethod;
    parent?: ProcInfo;
    /** Every name the proc declares at its own level. */
    locals: Map<string, Sym>;
}

export interface CompInfo {
    node: ListCompExpr | DictCompExpr;
    vars: Map<string, Sym>;
}

export function collectPatternNames(pat: DestrPattern, out: Name[] = []): Name[] {
    for (const item of pat.items) {
        if (item.type === 'id') {
            if (item.name.name !== '_') out.push(item.name);
        } else {
            collectPatternNames(item, out);
        }
    }
    return out;
}

export interface CallSite {
    call: CallExpr;
    /** The arity has been checked the way the compiler checks it. */
    checked: boolean;
}

const RAISE_ENDERS = new Set(['exit', 'exit_with_error']);

export class FileAnalysis {
    readonly lex: LexResult;
    readonly stmts: Stmt[];
    /** Lexer errors, then parser errors, in source order. */
    readonly syntaxErrors: SyntaxIssue[] = [];
    readonly diagnostics: Diag[] = [];
    readonly globals = new Map<string, Sym>();
    readonly exports = new Map<string, Sym>();
    readonly symbols: Sym[] = [];
    readonly occurrences: Occurrence[] = [];
    readonly idTargets = new Map<IdExpr, Target>();
    readonly procs: ProcInfo[] = [];
    readonly comps: CompInfo[] = [];
    readonly classes: ClassInfo[] = [];
    readonly selfClasses = new Map<SelfExpr, ClassInfo>();
    readonly superClasses = new Map<SuperCallExpr, ClassInfo>();
    readonly calls: CallSite[] = [];
    readonly imports: Sym[] = [];
    /** Uses the reserved low-level names: a file of the x86-64 runtime. */
    rawMode = false;

    private readonly procByNode = new Map<FuncStmt | AnonFuncExpr | ClassMethod, ProcInfo>();

    constructor(readonly uri: string, readonly text: string) {
        this.lex = tokenize(text);
        const parsed = parse(this.lex);
        this.stmts = parsed.stmts;
        this.collectSyntaxErrors(parsed.errors);
        new Walker(this).run();
        this.occurrences.sort((a, b) => a.start - b.start);
    }

    get hasSyntaxError(): boolean {
        return this.syntaxErrors.length > 0;
    }

    private collectSyntaxErrors(parseErrors: SyntaxIssue[]): void {
        // The compiler lexes the whole file before it parses any of it,
        // so a lexer error is the one it reports, wherever it is. What
        // the parser makes of a garbled token stream is noise.
        const lexErrors = this.lex.errors;
        if (lexErrors.length > 0) {
            for (const e of lexErrors) this.syntaxErrors.push(e);
        } else if (parseErrors.length > 0) {
            this.syntaxErrors.push(parseErrors[0]);
        }
    }

    registerProc(info: ProcInfo): void {
        this.procs.push(info);
        this.procByNode.set(info.node, info);
    }

    registerComp(info: CompInfo): void {
        this.comps.push(info);
    }

    registerClass(info: ClassInfo): void {
        this.classes.push(info);
    }

    procInfo(node: FuncStmt | AnonFuncExpr | ClassMethod): ProcInfo | undefined {
        return this.procByNode.get(node);
    }

    /** Innermost class context where `self` (and optionally `super`) is valid at `offset`. */
    selfClassAt(offset: number): { cls: ClassInfo; allowSuper: boolean } | undefined {
        let best: ClassInfo | undefined;
        for (const c of this.classes) {
            if (offset >= c.node.start && offset <= c.node.end) {
                if (!best || c.node.start >= best.node.start) best = c;
            }
        }
        if (!best) return undefined;
        for (const m of best.node.instMethods) {
            if (offset >= m.body.start && offset <= m.body.end) {
                return { cls: best, allowSuper: best.node.parent !== null };
            }
        }
        for (const fld of best.node.instFields) {
            if (offset >= fld.init.start && offset <= fld.init.end) {
                return { cls: best, allowSuper: false };
            }
        }
        return undefined;
    }

    /** The innermost proc whose body holds `offset`. */
    procAt(offset: number): ProcInfo | undefined {
        let best: ProcInfo | undefined;
        for (const p of this.procs) {
            if (offset >= p.node.start && offset <= p.node.end) {
                if (!best || p.node.start >= best.node.start) best = p;
            }
        }
        return best;
    }

    /** Enclosing list comprehensions whose scoped variables are active at `offset`. */
    private lexicalScopesAt(offset: number): Map<string, Sym>[] {
        const scopes: { start: number; map: Map<string, Sym> }[] = [];
        for (let p = this.procAt(offset); p; p = p.parent) {
            scopes.push({ start: p.node.start, map: p.locals });
        }
        for (const c of this.comps) {
            if (offset >= c.node.start && offset <= c.node.end && !(offset >= c.node.iter.start && offset <= c.node.iter.end)) {
                scopes.push({ start: c.node.start, map: c.vars });
            }
        }
        scopes.sort((a, b) => b.start - a.start);
        return scopes.map((s) => s.map);
    }

    occurrenceAt(offset: number): Occurrence | undefined {
        const occ = this.occurrences;
        let lo = 0;
        let hi = occ.length - 1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            const o = occ[mid];
            if (offset < o.start) hi = mid - 1;
            else if (offset > o.end) lo = mid + 1;
            else return o;
        }
        return undefined;
    }

    tokenAt(offset: number): Token | undefined {
        const toks = this.lex.tokens;
        let lo = 0;
        let hi = toks.length - 1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            const t = toks[mid];
            if (offset < t.start) hi = mid - 1;
            else if (offset >= t.end) lo = mid + 1;
            else return t;
        }
        return undefined;
    }

    commentAt(offset: number): Comment | undefined {
        for (const c of this.lex.comments) {
            if (c.start >= offset) break;
            if (offset > c.end) continue;
            if (!c.block) return c;
            const closed = c.end - c.start >= 4 && this.text.startsWith('*/', c.end - 2);
            if (!closed || offset < c.end) return c;
        }
        return undefined;
    }

    /** The string literal the offset is inside of, quotes excluded. */
    stringAt(offset: number): Token | undefined {
        const i = this.tokenIndexBefore(offset);
        if (i < 0) return undefined;
        const t = this.lex.tokens[i];
        if (t.kind !== 'STR') return undefined;
        const closed = t.end - t.start >= 2 && this.text[t.end - 1] === '"';
        if (offset < t.end || (!closed && offset <= t.end)) return t;
        return undefined;
    }

    /** If `offset` is inside an `f"..."` token, returns it and (if inside `{...}`) the expr part. */
    fstrAt(offset: number): { tok: Token; part?: Extract<FStrPart, { kind: 'expr' }> } | undefined {
        const i = this.tokenIndexBefore(offset);
        if (i < 0) return undefined;
        const t = this.lex.tokens[i];
        if (t.kind !== 'FSTR') return undefined;
        const closed = t.end - t.start >= 3 && this.text[t.end - 1] === '"';
        if (!(offset < t.end || (!closed && offset <= t.end))) return undefined;
        for (const p of t.fparts ?? []) {
            if (p.kind === 'expr' && offset >= p.start && offset <= p.end) {
                return { tok: t, part: p };
            }
        }
        return { tok: t };
    }

    /** Index of the last token that starts before `offset`, or -1. */
    tokenIndexBefore(offset: number): number {
        const toks = this.lex.tokens;
        let lo = 0;
        let hi = toks.length - 1;
        let ans = -1;
        while (lo <= hi) {
            const mid = (lo + hi) >> 1;
            if (toks[mid].start < offset) { ans = mid; lo = mid + 1; } else { hi = mid - 1; }
        }
        return ans;
    }

    /**
     * What `name` means at `offset`, for code that did not parse (someone
     * is typing): locals of the procs and comprehensions around it, then the file's names.
     */
    lookup(name: string, offset: number): Target {
        for (const map of this.lexicalScopesAt(offset)) {
            const s = map.get(name);
            if (s) return { t: 'sym', sym: s };
        }
        const g = this.globals.get(name);
        if (g) return { t: 'sym', sym: g };
        return classifyFree(name);
    }

    /** Every name that can be used at `offset`. */
    visibleSymbols(offset: number): Sym[] {
        const seen = new Set<string>();
        const out: Sym[] = [];
        for (const map of this.lexicalScopesAt(offset)) {
            for (const s of map.values()) {
                if (!seen.has(s.name)) { seen.add(s.name); out.push(s); }
            }
        }
        for (const s of this.globals.values()) {
            if (!seen.has(s.name)) { seen.add(s.name); out.push(s); }
        }
        return out;
    }
}

export function classifyFree(name: string): Target {
    if (raiser(name) || isInternalRaiser(name)) return { t: 'raiser', name };
    if (isBuiltin(name)) return { t: 'builtin', name };
    if (reservedGlobal(name)) return { t: 'reserved', name };
    if (name.startsWith('__')) return { t: 'raw', name };
    return { t: 'unresolved', name };
}

interface Scope {
    /** Declared so far, in the order the compiler sees them. */
    declared: Map<string, Sym>;
    /** Everything this body declares at its own level, wherever it is. */
    all: Map<string, Sym>;
    info?: ProcInfo;
    loopDepth: number;
    /** While default values are read: the parameters, which one can use only once they are declared. */
    waiting?: Set<string>;
}

interface MethodCtx {
    allowSelf: boolean;
    hasParent: boolean;
    allowSuper: boolean;
    cls?: ClassInfo;
}

class Walker {
    private readonly f: FileAnalysis;
    private readonly scopes: Scope[] = [];
    /** Enclosing list/dict comprehensions, innermost last, with the proc-scope depth of each. */
    private readonly compScopes: { vars: Map<string, Sym>; depth: number }[] = [];
    /** Enclosing nested procs, innermost last, with the scope depth of each. */
    private readonly nested: { name: string; sym: Sym; depth: number }[] = [];
    /** First top-level `proc` statement of each name: the compiler's arity table. */
    private readonly topArity = new Map<string, Arity>();
    /** Calls of the file's procs. Which of their names get another value is known at the end. */
    private readonly globalCalls: [Sym, IdExpr, CallExpr, Arity][] = [];
    /** Top-level `proc` statements after the first of their name, which the compiler refuses. */
    private readonly secondProcs = new Map<FuncStmt, FuncStmt>();
    private readonly topAllocated = new Set<string>();
    private readonly topClassNames = new Set<string>();
    private methodCtx: MethodCtx = { allowSelf: false, hasParent: false, allowSuper: false };
    private readonly lineOf: (offset: number) => number;

    constructor(f: FileAnalysis) {
        this.f = f;
        const starts = f.lex.lineStarts;
        this.lineOf = (offset: number): number => {
            let lo = 0;
            let hi = starts.length - 1;
            while (lo < hi) {
                const mid = (lo + hi + 1) >> 1;
                if (starts[mid] <= offset) lo = mid; else hi = mid - 1;
            }
            return lo + 1;
        };
    }

    run(): void {
        const f = this.f;
        const toks = f.lex.tokens;
        for (let i = 0; i + 1 < toks.length; i++) {
            const t = toks[i];
            if (t.kind === 'ID' && t.text.startsWith('__') && toks[i + 1].kind === 'LPAREN' && rawOp(t.text)) {
                f.rawMode = true;
                break;
            }
        }
        const top: Scope = { declared: new Map(), all: new Map(), loopDepth: 0 };
        this.scopes.push(top);
        this.predeclare(f.stmts, top, undefined, true);
        this.collectTopClasses(f.stmts);
        const firstProcs = new Map<string, FuncStmt>();
        for (const s of f.stmts) {
            if (s.type !== 'func') continue;
            const first = firstProcs.get(s.name.name);
            if (first) {
                this.secondProcs.set(s, first);
            } else {
                firstProcs.set(s.name.name, s);
                this.topArity.set(s.name.name, arityOf(s.params));
            }
        }
        for (const [name, sym] of top.all) f.globals.set(name, sym);
        this.block(f.stmts);
        this.finish();
    }

    private collectTopClasses(stmts: Stmt[]): void {
        for (const s of stmts) {
            switch (s.type) {
                case 'class':
                    this.topClassNames.add(s.name.name);
                    break;
                case 'if':
                    this.collectTopClasses(s.then.stmts);
                    for (let e = s.otherwise; e; ) {
                        if (isBlock(e)) { this.collectTopClasses(e.stmts); break; }
                        this.collectTopClasses(e.then.stmts);
                        e = e.otherwise;
                    }
                    break;
                case 'match':
                    for (const arm of s.arms) this.collectTopClasses(arm.body.stmts);
                    if (s.otherwise) this.collectTopClasses(s.otherwise.stmts);
                    break;
                case 'loop':
                case 'for':
                    this.collectTopClasses(s.body.stmts);
                    break;
                case 'try':
                    this.collectTopClasses(s.body.stmts);
                    for (const h of s.handlers) this.collectTopClasses(h.body.stmts);
                    if (s.finallyBody) this.collectTopClasses(s.finallyBody.stmts);
                    break;
                default:
                    break;
            }
        }
    }

    // ---- Declarations ---------------------------------------------------

    /**
     * Make a symbol for every name a body declares at its own level
     * (`cc_collect_declared`): allocs, procs, import aliases, loop
     * variables and except bindings, but nothing inside a nested proc.
     */
    private predeclare(stmts: Stmt[], scope: Scope, owner: ProcInfo | undefined, direct: boolean): void {
        for (const s of stmts) {
            switch (s.type) {
                case 'decl': {
                    const sym = this.declareIn(scope, owner, s.name, 'var', s, direct);
                    sym.init ??= s.init;
                    sym.typ ??= s.name.typ;
                    break;
                }
                case 'destr_decl':
                    for (const nm of collectPatternNames(s.pattern)) {
                        this.declareIn(scope, owner, nm, 'var', s, direct);
                    }
                    this.bindPatternInits(s.pattern, s.init, scope);
                    break;
                case 'func': {
                    const sym = this.declareIn(scope, owner, s.name, 'proc', s, direct);
                    if (sym.node === s) sym.params = s.params;
                    break;
                }
                case 'class':
                    this.declareIn(scope, owner, s.name, 'class', s, direct);
                    break;
                case 'import': {
                    const sym = this.declareIn(scope, owner, s.alias, 'import', s, false);
                    if (sym.node === s) {
                        sym.importPath = s.path;
                        this.f.imports.push(sym);
                    }
                    break;
                }
                case 'if':
                    this.predeclare(s.then.stmts, scope, owner, false);
                    for (let e = s.otherwise; e; ) {
                        if (isBlock(e)) {
                            this.predeclare(e.stmts, scope, owner, false);
                            break;
                        }
                        this.predeclare(e.then.stmts, scope, owner, false);
                        e = e.otherwise;
                    }
                    break;
                case 'match':
                    for (const arm of s.arms) this.predeclare(arm.body.stmts, scope, owner, false);
                    if (s.otherwise) this.predeclare(s.otherwise.stmts, scope, owner, false);
                    break;
                case 'loop':
                    this.predeclare(s.body.stmts, scope, owner, false);
                    break;
                case 'for': {
                    this.predeclareForTarget(s.name, scope, owner, s, s.iter, s.name2 ? 0 : undefined);
                    if (s.name2) this.predeclareForTarget(s.name2, scope, owner, s, s.iter, 1);
                    this.predeclare(s.body.stmts, scope, owner, false);
                    break;
                }
                case 'try':
                    this.predeclare(s.body.stmts, scope, owner, false);
                    for (const h of s.handlers) {
                        if (h.name) this.declareIn(scope, owner, h.name, 'except', s, false);
                        this.predeclare(h.body.stmts, scope, owner, false);
                    }
                    if (s.finallyBody) this.predeclare(s.finallyBody.stmts, scope, owner, false);
                    break;
                default:
                    break;
            }
        }
    }

    private predeclareForTarget(
        target: ForTarget, scope: Scope, owner: ProcInfo | undefined, stmt: Stmt, iter: Expr, idx?: 0 | 1
    ): void {
        if (isDestrPattern(target)) {
            for (const nm of collectPatternNames(target)) {
                this.declareIn(scope, owner, nm, 'loopvar', stmt, false);
            }
        } else {
            const sym = this.declareIn(scope, owner, target, 'loopvar', stmt, false);
            if (sym.node === stmt) {
                sym.iter = iter;
                if (idx !== undefined) sym.loopVarIndex = idx;
            }
        }
    }

    private declareIn(scope: Scope, owner: ProcInfo | undefined, name: Name, kind: SymKind, node: Stmt, direct: boolean): Sym {
        const existing = scope.all.get(name.name);
        if (existing) return existing;
        const f = this.f;
        const sym: Sym = {
            name: name.name, kind,
            global: owner === undefined,
            start: name.start, end: name.end,
            declStart: node.start, declEnd: node.end,
            file: f, owner: owner?.sym, node,
            refs: [], reads: 0, writes: 0,
            exported: owner === undefined && direct && (kind === 'var' || kind === 'proc' || kind === 'class')
        };
        if (kind === 'proc' || kind === 'var' || kind === 'class') sym.doc = docComment(f, node);
        scope.all.set(name.name, sym);
        f.symbols.push(sym);
        if (sym.exported) f.exports.set(sym.name, sym);
        return sym;
    }

    private bindPatternInits(pat: DestrPattern, init: Expr | undefined, scope: Scope): void {
        if (!init || init.type !== 'list' || init.elems.some((x) => x.type === 'spread') || init.elems.length !== pat.items.length) return;
        for (let i = 0; i < pat.items.length; i++) {
            const item = pat.items[i];
            const elem = init.elems[i];
            if (item.type === 'id') {
                if (item.name.name !== '_') {
                    const sym = scope.all.get(item.name.name);
                    if (sym && sym.init === undefined) sym.init = elem;
                }
            } else {
                this.bindPatternInits(item, elem, scope);
            }
        }
    }

    private newParam(owner: ProcInfo, p: Name, node: FuncStmt | AnonFuncExpr | ClassMethod): Sym {
        const sym: Sym = {
            name: p.name, kind: 'param', global: false,
            start: p.start, end: p.end, declStart: p.start, declEnd: p.end,
            file: this.f, owner: owner.sym, node, typ: p.typ,
            refs: [], reads: 0, writes: 0, exported: false
        };
        this.f.symbols.push(sym);
        return sym;
    }

    /**
     * The parameters of a proc go into its scope. A default value is worked
     * out for each call that needs it, and sees the parameters before its
     * own and what is outside of the proc, but nothing of the body.
     */
    private parameters(node: FuncStmt | AnonFuncExpr | ClassMethod, info: ProcInfo, scope: Scope): void {
        const head: Scope = {
            declared: new Map(), all: new Map(), info, loopDepth: 0,
            waiting: new Set(node.params.map((p) => p.name))
        };
        for (const p of node.params) {
            if (p.value) {
                const text = this.f.text.slice(p.value.start, p.value.end).replace(/\s+/g, ' ');
                p.valueText = text.length > 40 ? text.slice(0, 39) + '…' : text;
                this.scopes.push(head);
                this.expr(p.value);
                this.scopes.pop();
            }
            const ps = this.newParam(info, p, node);
            ps.refs.push({ start: p.start, end: p.end, write: true, decl: true });
            this.f.occurrences.push({ start: p.start, end: p.end, target: { t: 'sym', sym: ps }, call: false, decl: true, write: true });
            for (const s of [scope, head]) {
                s.declared.set(p.name, ps);
                s.all.set(p.name, ps);
            }
        }
    }

    // ---- Statements -----------------------------------------------------

    private get scope(): Scope {
        return this.scopes[this.scopes.length - 1];
    }

    private get inProc(): boolean {
        return this.scopes.length > 1;
    }

    private block(stmts: Stmt[]): void {
        let dead: Stmt | undefined;
        for (const s of stmts) {
            this.stmt(s);
            if (!dead && s !== stmts[stmts.length - 1] && this.endsFlow(s)) dead = s;
        }
        if (dead) {
            const i = stmts.indexOf(dead);
            const from = stmts[i + 1];
            const to = stmts[stmts.length - 1];
            this.f.diagnostics.push({
                severity: 'hint', code: 'unreachable', unnecessary: true,
                message: 'Unreachable code: nothing after `' + this.enderName(dead) + '` runs.',
                start: from.start, end: to.end
            });
        }
    }

    private endsFlow(s: Stmt): boolean {
        if (s.type === 'return' || s.type === 'break' || s.type === 'continue') return true;
        if (s.type === 'expr' && s.expr.type === 'call' && s.expr.callee.type === 'id') {
            const n = s.expr.callee.name;
            const t = this.f.idTargets.get(s.expr.callee);
            if (t && t.t === 'raiser') return true;
            if (t && t.t === 'builtin' && RAISE_ENDERS.has(n)) return true;
        }
        return false;
    }

    private enderName(s: Stmt): string {
        if (s.type === 'expr' && s.expr.type === 'call' && s.expr.callee.type === 'id') return s.expr.callee.name + '(...)';
        return s.type;
    }

    private stmt(s: Stmt): void {
        const f = this.f;
        switch (s.type) {
            case 'emit':
            case 'facts':
                this.expr(s.expr);
                break;
            case 'decl': {
                if (!this.inProc) {
                    if (this.topAllocated.has(s.name.name)) {
                        const first = this.scope.all.get(s.name.name);
                        f.diagnostics.push({
                            severity: 'error', code: 'duplicate-alloc',
                            message: "SyntaxError: '" + s.name.name + "' is already declared at the top level. Drop the `alloc` to assign to it.",
                            start: s.name.start, end: s.name.end,
                            related: first ? [{ span: first, message: 'First declared here.' }] : undefined
                        });
                    }
                    this.topAllocated.add(s.name.name);
                }
                this.expr(s.init);
                this.declare(s.name);
                this.type(s.name.typ);
                break;
            }
            case 'destr_decl': {
                const pnames = collectPatternNames(s.pattern);
                if (!this.inProc) {
                    for (const nm of pnames) {
                        if (this.topAllocated.has(nm.name)) {
                            const first = this.scope.all.get(nm.name);
                            f.diagnostics.push({
                                severity: 'error', code: 'duplicate-alloc',
                                message: "SyntaxError: '" + nm.name + "' is already declared at the top level. Drop the `alloc` to assign to it.",
                                start: nm.start, end: nm.end,
                                related: first ? [{ span: first, message: 'First declared here.' }] : undefined
                            });
                        }
                        this.topAllocated.add(nm.name);
                    }
                }
                this.expr(s.init);
                for (const nm of pnames) this.declare(nm);
                break;
            }
            case 'assign': {
                this.expr(s.value);
                const target = this.resolve(s.name, false);
                this.note(s.name, target, { write: true });
                if (s.augOp && target.t === 'sym') {
                    // Compound assignment reads the variable before writing it back.
                    target.sym.reads++;
                }
                if (target.t !== 'sym') {
                    this.undeclaredStore(s.name, target, Boolean(s.augOp));
                }
                break;
            }
            case 'destr_assign': {
                this.expr(s.value);
                for (const nm of collectPatternNames(s.pattern)) {
                    const target = this.resolve(nm, false);
                    this.note(nm, target, { write: true });
                    if (target.t !== 'sym') {
                        this.undeclaredStore(nm, target, true);
                    }
                }
                break;
            }
            case 'attr_assign': {
                this.expr(s.obj);
                this.expr(s.value);
                this.f.occurrences.push({
                    start: s.attr.start, end: s.attr.end,
                    target: { t: 'member', obj: s.obj, name: s.attr.name },
                    call: false, decl: false, write: true
                });
                if (!s.augOp) this.recordField(s.obj, s.attr.name, s.attr, s.value);
                break;
            }
            case 'index_assign':
                this.expr(s.obj);
                this.expr(s.index);
                this.expr(s.value);
                if (!s.augOp && s.index.type === 'str' && /^[A-Za-z_][A-Za-z0-9_]*$/.test(s.index.value)) {
                    this.recordField(s.obj, s.index.value, { start: s.index.start + 1, end: s.index.end - 1 }, s.value);
                }
                break;
            case 'expr':
                this.expr(s.expr);
                this.noEffect(s.expr);
                break;
            case 'import':
                this.declare(s.alias);
                break;
            case 'if': {
                this.expr(s.cond);
                this.block(s.then.stmts);
                if (s.otherwise) {
                    if (isBlock(s.otherwise)) this.block(s.otherwise.stmts);
                    else this.stmt(s.otherwise);
                }
                break;
            }
            case 'match': {
                this.expr(s.subject);
                for (const arm of s.arms) {
                    for (const p of arm.patterns) this.expr(p);
                    this.block(arm.body.stmts);
                }
                if (s.otherwise) this.block(s.otherwise.stmts);
                break;
            }
            case 'loop':
                this.expr(s.cond);
                this.scope.loopDepth++;
                this.block(s.body.stmts);
                this.scope.loopDepth--;
                break;
            case 'for':
                this.expr(s.iter);
                this.declareForTarget(s.name);
                if (s.name2) this.declareForTarget(s.name2);
                this.scope.loopDepth++;
                this.block(s.body.stmts);
                this.scope.loopDepth--;
                break;
            case 'try':
                this.block(s.body.stmts);
                for (const h of s.handlers) {
                    if (h.name) this.declare(h.name);
                    this.block(h.body.stmts);
                }
                if (s.finallyBody) this.block(s.finallyBody.stmts);
                break;
            case 'func':
                this.func(s);
                break;
            case 'class':
                this.classStmt(s);
                break;
            case 'return':
                if (!this.inProc) {
                    f.diagnostics.push({
                        severity: 'error', code: 'return-outside-proc',
                        message: "SyntaxError: 'return' outside of a proc. To stop the program, use `exit(0)`.",
                        start: s.start, end: s.start + 6
                    });
                }
                this.expr(s.expr);
                break;
            case 'break':
            case 'continue':
                if (this.scope.loopDepth === 0) {
                    f.diagnostics.push({
                        severity: 'error', code: s.type + '-outside-loop',
                        message: "SyntaxError: '" + s.type + "' outside of loop",
                        start: s.start, end: s.end
                    });
                }
                break;
        }
    }

    private func(s: FuncStmt): void {
        const f = this.f;
        const enclosing = this.scope;
        const nested = this.inProc;
        const sym = enclosing.all.get(s.name.name);
        const isFirst = sym !== undefined && sym.node === s;

        if (sym) {
            sym.refs.push({ start: s.name.start, end: s.name.end, write: true, decl: true });
            f.occurrences.push({
                start: s.name.start, end: s.name.end,
                target: { t: 'sym', sym }, call: false, decl: true, write: true
            });
            const first = this.secondProcs.get(s);
            if (first) {
                f.diagnostics.push({
                    severity: 'error', code: 'duplicate-alloc',
                    message: "SyntaxError: '" + s.name.name + "' is already declared at the top level",
                    start: s.name.start, end: s.name.end,
                    related: [{ span: first.name, message: 'First declared here.' }]
                });
            } else if (!isFirst) {
                f.diagnostics.push({
                    severity: 'warning', code: 'redefined',
                    message: "'" + s.name.name + "' is already defined in this " + (nested ? 'proc' : 'file') +
                        (sym.kind === 'proc' ? '. The later definition replaces the earlier one.' : ' as a variable.'),
                    start: s.name.start, end: s.name.end,
                    related: [{ span: sym, message: 'First defined here.' }]
                });
            }
        }
        if (!f.rawMode && raiser(s.name.name)) {
            f.diagnostics.push({
                severity: 'warning', code: 'shadows-builtin',
                message: "A call to " + s.name.name + '(...) always raises an error and never runs this proc. Pick another name.',
                start: s.name.start, end: s.name.end
            });
        }

        const parentInfo = enclosing.info;
        // A second definition of the same name still gets its own body
        // analysed, under a symbol of its own that nothing else sees.
        const procSym: Sym = isFirst && sym ? sym : {
            name: s.name.name, kind: 'proc', global: !nested,
            start: s.name.start, end: s.name.end, declStart: s.start, declEnd: s.end,
            file: f, owner: parentInfo?.sym, node: s, params: s.params,
            refs: [], reads: 1, writes: 0, exported: false
        };
        const info: ProcInfo = { sym: procSym, node: s, parent: parentInfo, locals: new Map() };
        f.registerProc(info);

        if (nested) {
            // Declared before the body, so the proc can call itself.
            if (sym) enclosing.declared.set(s.name.name, sym);
            this.nested.push({ name: s.name.name, sym: procSym, depth: this.scopes.length });
        }

        const scope: Scope = { declared: new Map(), all: new Map(), info, loopDepth: 0 };
        this.parameters(s, info, scope);
        this.predeclare(s.body.stmts, scope, info, false);
        for (const [name, lsym] of scope.all) info.locals.set(name, lsym);

        this.scopes.push(scope);
        this.headTypes(s);
        this.block(s.body.stmts);
        this.scopes.pop();
        if (nested) this.nested.pop();
    }

    private anonFunc(e: AnonFuncExpr): void {
        const f = this.f;
        const enclosing = this.scope;
        const parentInfo = enclosing.info;
        const procSym: Sym = {
            name: '<anonymous>', kind: 'proc', global: false,
            start: e.start, end: e.headEnd, declStart: e.start, declEnd: e.end,
            file: f, owner: parentInfo?.sym, node: e, params: e.params,
            refs: [], reads: 1, writes: 0, exported: false
        };
        const info: ProcInfo = { sym: procSym, node: e, parent: parentInfo, locals: new Map() };
        f.registerProc(info);

        const scope: Scope = { declared: new Map(), all: new Map(), info, loopDepth: 0 };
        this.parameters(e, info, scope);
        this.predeclare(e.body.stmts, scope, info, false);
        for (const [nm, lsym] of scope.all) info.locals.set(nm, lsym);

        this.scopes.push(scope);
        this.headTypes(e);
        this.block(e.body.stmts);
        this.scopes.pop();
    }

    private declareForTarget(target: ForTarget): void {
        if (isDestrPattern(target)) {
            for (const nm of collectPatternNames(target)) this.declare(nm);
        } else {
            this.declare(target);
        }
    }

    private classStmt(s: ClassStmt): void {
        const f = this.f;
        const enclosing = this.scope;
        if (!this.inProc) {
            if (this.topAllocated.has(s.name.name)) {
                const first = enclosing.all.get(s.name.name);
                f.diagnostics.push({
                    severity: 'error', code: 'duplicate-alloc',
                    message: "SyntaxError: '" + s.name.name + "' is already declared at the top level",
                    start: s.name.start, end: s.name.end,
                    related: first ? [{ span: first, message: 'First declared here.' }] : undefined
                });
            }
            this.topAllocated.add(s.name.name);
        }

        // 1. Evaluate parent class in enclosing scope & method context.
        if (s.parent) this.expr(s.parent);

        // 2. Declare the class name before walking members so methods/statics see it.
        this.declare(s.name);
        const existingSym = enclosing.all.get(s.name.name);
        const isFirst = existingSym !== undefined && existingSym.node === s;
        const clsSym: Sym = isFirst && existingSym ? existingSym : {
            name: s.name.name, kind: 'class', global: !this.inProc,
            start: s.name.start, end: s.name.end, declStart: s.start, declEnd: s.end,
            file: f, owner: enclosing.info?.sym, node: s,
            refs: [{ start: s.name.start, end: s.name.end, write: true, decl: true }],
            reads: 1, writes: 0, exported: false
        };
        const info: ClassInfo = {
            sym: clsSym, node: s,
            statics: new Map(), declaredFields: new Map(), instFields: new Map(), instMethods: new Map()
        };
        clsSym.classInfo = info;
        f.registerClass(info);

        // Pre-register member symbols so methods and field initializers can resolve each other.
        const regField = (fld: ClassField): Sym => {
            const mSym: Sym = {
                name: fld.name.name, kind: 'field', global: false, isStatic: fld.isStatic,
                start: fld.name.start, end: fld.name.end, declStart: fld.start, declEnd: fld.end,
                file: f, owner: clsSym, node: fld, init: fld.init,
                doc: docComment(f, fld),
                refs: [{ start: fld.name.start, end: fld.name.end, write: true, decl: true }],
                reads: 1, writes: 0, exported: false
            };
            f.symbols.push(mSym);
            f.occurrences.push({
                start: fld.name.start, end: fld.name.end,
                target: { t: 'sym', sym: mSym }, call: false, decl: true, write: true
            });
            return mSym;
        };
        const regMethod = (m: ClassMethod): Sym => {
            const mSym: Sym = {
                name: m.name.name, kind: 'method', global: false, isStatic: m.isStatic,
                start: m.name.start, end: m.name.end, declStart: m.start, declEnd: m.end,
                file: f, owner: clsSym, node: m, params: m.params,
                doc: docComment(f, m),
                refs: [{ start: m.name.start, end: m.name.end, write: true, decl: true }],
                reads: 1, writes: 0, exported: false
            };
            f.symbols.push(mSym);
            f.occurrences.push({
                start: m.name.start, end: m.name.end,
                target: { t: 'sym', sym: mSym }, call: false, decl: true, write: true
            });
            return mSym;
        };

        for (const sf of s.staticFields) info.statics.set(sf.name.name, regField(sf));
        for (const sm of s.staticMethods) info.statics.set(sm.name.name, regMethod(sm));
        for (const fld of s.instFields) {
            const fSym = regField(fld);
            info.declaredFields.set(fld.name.name, fSym);
            info.instFields.set(fld.name.name, { name: fld.name.name, span: fld.name, value: fld.init, file: f });
        }
        for (const im of s.instMethods) info.instMethods.set(im.name.name, regMethod(im));

        const savedCtx = this.methodCtx;

        // 3. Static methods (no self/super).
        this.methodCtx = { allowSelf: false, hasParent: false, allowSuper: false, cls: info };
        for (const sm of s.staticMethods) {
            this.classMethod(sm, info.statics.get(sm.name.name)!);
        }

        // 4. Instance fields (`self` allowed, `super` NOT allowed).
        this.methodCtx = { allowSelf: true, hasParent: false, allowSuper: false, cls: info };
        for (const fld of s.instFields) {
            this.expr(fld.init);
        }

        // 5. Instance methods (`self` allowed, `super` allowed if extending a parent).
        this.methodCtx = { allowSelf: true, hasParent: s.parent !== null, allowSuper: true, cls: info };
        for (const im of s.instMethods) {
            this.classMethod(im, info.instMethods.get(im.name.name)!);
        }

        // 6. Static fields (no self/super).
        this.methodCtx = { allowSelf: false, hasParent: false, allowSuper: false, cls: info };
        for (const sf of s.staticFields) {
            this.expr(sf.init);
        }

        this.methodCtx = savedCtx;
    }

    private classMethod(m: ClassMethod, methSym: Sym): void {
        const f = this.f;
        const enclosing = this.scope;
        const info: ProcInfo = { sym: methSym, node: m, parent: enclosing.info, locals: new Map() };
        f.registerProc(info);

        const scope: Scope = { declared: new Map(), all: new Map(), info, loopDepth: 0 };
        this.parameters(m, info, scope);
        this.predeclare(m.body.stmts, scope, info, false);
        for (const [nm, lsym] of scope.all) info.locals.set(nm, lsym);

        this.scopes.push(scope);
        this.headTypes(m);
        this.block(m.body.stmts);
        this.scopes.pop();
    }

    /** `alloc`, `for`, `except` and `import` all bind a name in the current body. */
    private declare(name: Name): void {
        const scope = this.scope;
        const sym = scope.all.get(name.name);
        if (!sym) return;
        scope.declared.set(name.name, sym);
        const first = sym.start === name.start;
        sym.refs.push({ start: name.start, end: name.end, write: true, decl: true });
        if (!first) sym.writes++;
        this.f.occurrences.push({
            start: name.start, end: name.end,
            target: { t: 'sym', sym }, call: false, decl: true, write: true
        });
    }

    private recordField(obj: Expr, name: string, span: Span, value: Expr): void {
        if (obj.type === 'self') {
            if (this.methodCtx.allowSelf && this.methodCtx.cls) {
                const cls = this.methodCtx.cls;
                if (!cls.instMethods.has(name) && !cls.declaredFields.has(name) && !cls.instFields.has(name)) {
                    cls.instFields.set(name, { name, span, value, file: this.f });
                }
            }
            return;
        }
        if (obj.type !== 'id') return;
        const t = this.f.idTargets.get(obj);
        if (!t || t.t !== 'sym' || t.sym.file !== this.f) return;
        const sym = t.sym;
        if (sym.kind !== 'var') return;
        sym.fields ??= new Map();
        if (!sym.fields.has(name)) sym.fields.set(name, { name, span, value, file: this.f });
    }

    // ---- Names ----------------------------------------------------------

    /** `cc_lookup_comp_var`: innermost enclosing comprehension variable, unless shadowed by an inner proc. */
    private lookupCompVar(name: string): Sym | undefined {
        for (let i = this.compScopes.length - 1; i >= 0; i--) {
            const c = this.compScopes[i];
            const sym = c.vars.get(name);
            if (!sym) continue;
            for (let d = c.depth + 1; d < this.scopes.length; d++) {
                if (this.scopes[d].declared.has(name)) return undefined;
            }
            return sym;
        }
        return undefined;
    }

    /**
     * What a name means where the walk stands: the compiler's
     * `cc_resolve_load`, plus the cases it leaves to run time.
     */
    private resolve(name: Name, isCall: boolean): Target {
        const n = name.name;
        const comp = this.lookupCompVar(n);
        if (comp) return { t: 'sym', sym: comp };
        const scopes = this.scopes;
        for (let i = scopes.length - 1; i >= 1; i--) {
            const s = scopes[i].declared.get(n);
            if (s) return { t: 'sym', sym: s };
            if (scopes[i].waiting?.has(n)) {
                this.f.diagnostics.push({
                    severity: 'error', code: 'default-value',
                    message: "SyntaxError: a default value cannot use '" + n + "', which gets its own value later",
                    start: name.start, end: name.end
                });
                return { t: 'raw', name: n };
            }
        }
        const top = scopes[0].all.get(n);
        // `cc_check_not_declared_later`: a nested proc reaching for a name
        // an enclosing proc only declares further down.
        if (scopes.length > 2 && !reservedGlobal(n) && !top) {
            for (let i = 1; i < scopes.length - 1; i++) {
                const later = scopes[i].all.get(n);
                if (later) {
                    this.f.diagnostics.push({
                        severity: 'error', code: 'captured-before-declared',
                        message: "SyntaxError: '" + n + "' is used in a nested proc before the enclosing proc declares it. Move its `alloc` above the nested proc.",
                        start: name.start, end: name.end,
                        related: [{ span: later, message: "'" + n + "' is declared here." }]
                    });
                    return { t: 'sym', sym: later };
                }
            }
        }
        if (top) {
            if (!this.inProc && !isCall && top.kind !== 'proc' && !scopes[0].declared.has(n)) {
                this.f.diagnostics.push({
                    severity: 'warning', code: 'used-before-alloc',
                    message: "'" + n + "' is used before its `alloc` on line " + this.lineOf(top.start) + ' has run.',
                    start: name.start, end: name.end
                });
            }
            return { t: 'sym', sym: top };
        }
        if (scopes.length > 1) {
            const own = scopes[scopes.length - 1].all.get(n);
            if (own) {
                this.f.diagnostics.push({
                    severity: 'warning', code: 'used-before-alloc',
                    message: "'" + n + "' is used before its `alloc` on line " + this.lineOf(own.start) + '. At this point the name does not exist yet.',
                    start: name.start, end: name.end
                });
                return { t: 'sym', sym: own };
            }
        }
        return classifyFree(n);
    }

    private note(name: Span, target: Target, how: { write?: boolean; call?: boolean }): void {
        const write = how.write === true;
        this.f.occurrences.push({
            start: name.start, end: name.end, target,
            call: how.call === true, decl: false, write
        });
        if (target.t === 'sym') {
            target.sym.refs.push({ start: name.start, end: name.end, write, decl: false });
            if (write) target.sym.writes++; else target.sym.reads++;
        }
    }

    private undeclaredStore(name: Name, target: Target, aug = false): void {
        if (this.f.rawMode) return;
        let message = aug
            ? "'" + name.name + "' is not defined. Declare it with `alloc " + name.name + ' := ...` first.'
            : "'" + name.name + "' has not been declared. Write `alloc " + name.name + ' := ...` to create it.';
        if (target.t === 'builtin' || target.t === 'raiser') {
            message = "'" + name.name + "' is a builtin, not a variable. Declare your own with `alloc`.";
        } else if (target.t === 'reserved' || target.t === 'raw') {
            return;
        }
        this.f.diagnostics.push({
            severity: 'warning', code: 'undeclared-assignment', message,
            start: name.start, end: name.end
        });
    }

    private noEffect(e: Expr): void {
        if (e.type === 'call' || e.type === 'super_call') return;
        if (e.type === 'id' && Object.prototype.hasOwnProperty.call(FOREIGN_WORDS, e.name)) {
            const t = this.f.idTargets.get(e);
            if (!t || t.t === 'unresolved') {
                // Replace the "not defined" warning with the useful one.
                const ds = this.f.diagnostics;
                for (let i = ds.length - 1; i >= 0; i--) {
                    if (ds[i].code === 'undefined-name' && ds[i].start === e.start) ds.splice(i, 1);
                }
                ds.push({
                    severity: 'warning', code: 'foreign-keyword',
                    message: '`' + e.name + '` is not an OMG keyword. ' + FOREIGN_WORDS[e.name],
                    start: e.start, end: e.end
                });
                return;
            }
        }
        this.f.diagnostics.push({
            severity: 'warning', code: 'no-effect',
            message: 'This statement does nothing: the value is worked out and thrown away. Did you mean `emit`, a call, or `:=`?',
            start: e.start, end: e.end
        });
    }

    // ---- Types ----------------------------------------------------------

    private headTypes(p: FuncStmt | AnonFuncExpr | ClassMethod): void {
        for (const name of p.params) this.type(name.typ);
        this.type(p.result);
    }

    /** The classes in a type are names like any other. */
    private type(t: TypeRef | undefined): void {
        for (const part of t?.parts ?? []) {
            this.type(part.inner);
            const cls = part.cls;
            if (!cls) continue;
            const meant = cls.type === 'id' && Object.prototype.hasOwnProperty.call(TYPE_OTHER_NAMES, cls.name)
                ? TYPE_OTHER_NAMES[cls.name] : undefined;
            if (cls.type === 'id' && meant && !this.scopes.some((s) => s.all.has(cls.name))) {
                this.f.diagnostics.push({
                    severity: 'error', code: 'unknown-type',
                    message: "SyntaxError: There is no type '" + cls.name + "'. It is called '" + meant + "'",
                    start: cls.start, end: cls.end
                });
                continue;
            }
            this.expr(cls);
        }
    }

    // ---- Expressions ----------------------------------------------------

    private expr(e: Expr): void {
        const f = this.f;
        switch (e.type) {
            case 'num':
            case 'str':
            case 'bool':
            case 'none':
                break;
            case 'fstr':
                for (const p of e.parts) this.expr(p);
                break;
            case 'anon_func':
                this.anonFunc(e);
                break;
            case 'id': {
                const target = this.resolve(e, false);
                f.idTargets.set(e, target);
                this.note(e, target, {});
                this.checkBareName(e, target);
                break;
            }
            case 'self': {
                if (!this.methodCtx.allowSelf) {
                    f.diagnostics.push({
                        severity: 'error', code: 'self-outside-method',
                        message: "SyntaxError: 'self' can only be used inside an instance method",
                        start: e.start, end: e.end
                    });
                } else if (this.methodCtx.cls) {
                    f.selfClasses.set(e, this.methodCtx.cls);
                }
                break;
            }
            case 'super_call': {
                if (!this.methodCtx.allowSuper) {
                    f.diagnostics.push({
                        severity: 'error', code: 'super-outside-method',
                        message: "SyntaxError: 'super' can only be used inside an instance method",
                        start: e.start, end: e.start + 5
                    });
                } else if (!this.methodCtx.hasParent) {
                    f.diagnostics.push({
                        severity: 'error', code: 'super-without-parent',
                        message: "SyntaxError: 'super' can only be used in a class that extends a parent class",
                        start: e.start, end: e.start + 5
                    });
                } else if (this.methodCtx.cls) {
                    f.superClasses.set(e, this.methodCtx.cls);
                    f.occurrences.push({
                        start: e.method.start, end: e.method.end,
                        target: { t: 'super_member', cls: this.methodCtx.cls, name: e.method.name },
                        call: true, decl: false, write: false
                    });
                }
                for (const a of e.args) this.expr(a);
                break;
            }
            case 'spread':
                this.expr(e.expr);
                break;
            case 'list':
                for (const x of e.elems) this.expr(x);
                break;
            case 'list_comp':
            case 'dict_comp': {
                this.expr(e.iter);
                const vars = new Map<string, Sym>();
                const makeVar = (nm: Name, iter: Expr | undefined, idx?: 0 | 1): Sym => {
                    const sym: Sym = {
                        name: nm.name, kind: 'loopvar', global: false,
                        start: nm.start, end: nm.end,
                        declStart: e.start, declEnd: e.end,
                        file: f, owner: this.scope.info?.sym, node: e,
                        iter, loopVarIndex: idx,
                        refs: [{ start: nm.start, end: nm.end, write: true, decl: true }],
                        reads: 0, writes: 0, exported: false
                    };
                    f.symbols.push(sym);
                    f.occurrences.push({
                        start: nm.start, end: nm.end,
                        target: { t: 'sym', sym }, call: false, decl: true, write: true
                    });
                    vars.set(nm.name, sym);
                    return sym;
                };
                const bindTarget = (target: ForTarget, idx?: 0 | 1): void => {
                    if (isDestrPattern(target)) {
                        for (const nm of collectPatternNames(target)) makeVar(nm, undefined);
                    } else {
                        makeVar(target, e.iter, idx);
                    }
                };
                bindTarget(e.name, e.name2 ? 0 : undefined);
                if (e.name2) bindTarget(e.name2, 1);
                f.registerComp({ node: e, vars });
                this.compScopes.push({ vars, depth: this.scopes.length - 1 });
                if (e.cond) this.expr(e.cond);
                if (e.type === 'list_comp') {
                    this.expr(e.elem);
                } else {
                    this.expr(e.key);
                    this.expr(e.value);
                }
                this.compScopes.pop();
                break;
            }
            case 'range':
                this.expr(e.from);
                this.expr(e.to);
                break;
            case 'ternary':
                this.expr(e.cond);
                this.expr(e.then);
                this.expr(e.otherwise);
                break;
            case 'coalesce':
                this.expr(e.left);
                this.expr(e.right);
                break;
            case 'dict':
                for (const p of e.pairs) {
                    if (p.spread) {
                        this.expr(p.expr);
                    } else {
                        f.occurrences.push({
                            start: p.key.start, end: p.key.end,
                            target: { t: 'key', dict: e, name: p.key.name },
                            call: false, decl: true, write: false
                        });
                        this.expr(p.value);
                    }
                }
                break;
            case 'index':
                this.expr(e.obj);
                this.expr(e.index);
                break;
            case 'slice':
                this.expr(e.obj);
                if (e.from) this.expr(e.from);
                if (e.to) this.expr(e.to);
                if (e.step) this.expr(e.step);
                break;
            case 'dot':
                this.expr(e.obj);
                f.occurrences.push({
                    start: e.attr.start, end: e.attr.end,
                    target: { t: 'member', obj: e.obj, name: e.attr.name },
                    call: false, decl: false, write: false
                });
                break;
            case 'unary':
                this.expr(e.operand);
                break;
            case 'bin':
                this.expr(e.left);
                this.expr(e.right);
                break;
            case 'call':
                this.call(e);
                break;
        }
    }

    private call(e: CallExpr): void {
        const f = this.f;
        const callee = e.callee;
        if (callee.type !== 'id') {
            this.expr(callee);
            if (callee.type === 'dot') {
                const occ = f.occurrences[f.occurrences.length - 1];
                if (occ && occ.start === callee.attr.start) occ.call = true;
            }
            for (const a of e.args) this.expr(a);
            f.calls.push({ call: e, checked: false });
            return;
        }

        const name = callee.name;
        const site: CallSite = { call: e, checked: false };
        f.calls.push(site);

        // The compiler's order: raise helpers, then builtins unless the
        // program has a proc or class of its own with that name, then names
        // bound to a value, then top-level procs.
        if (raiser(name) || isInternalRaiser(name)) {
            const target: Target = { t: 'raiser', name };
            f.idTargets.set(callee, target);
            this.note(callee, target, { call: true });
            site.checked = true;
            const doc = raiser(name);
            if (doc && e.args.length > doc.maxArgs) {
                f.diagnostics.push({
                    severity: 'warning', code: 'builtin-arity',
                    message: name + (doc.maxArgs === 1 ? '() takes one message' : '() takes a kind and a message') + '. This raises a TypeError when it runs.',
                    start: e.args[doc.maxArgs].start, end: e.args[e.args.length - 1].end
                });
            }
            if (doc?.maxArgs === 2 && e.args.length > 1) {
                const kind = e.args[0];
                if (kind.type === 'str' && kind.value.split('.').some((part) => !/^[A-Za-z_]\w*$/.test(part) || isKeyword(part))) {
                    f.diagnostics.push({
                        severity: 'error', code: 'syntax',
                        message: "The kind of an error is a name such as 'ValueError'",
                        start: kind.start, end: kind.end
                    });
                }
            }
            for (const a of e.args) this.expr(a);
            return;
        }
        if (isBuiltin(name) && !f.rawMode && !this.hasOwnProc(name)) {
            const target: Target = { t: 'builtin', name };
            f.idTargets.set(callee, target);
            this.note(callee, target, { call: true });
            site.checked = true;
            const doc = builtin(name)!;
            const got = e.args.length;
            if (got < doc.minArgs || got > doc.maxArgs) {
                const want = doc.minArgs === doc.maxArgs
                    ? String(doc.minArgs)
                    : doc.minArgs + ' or ' + doc.maxArgs;
                f.diagnostics.push({
                    severity: 'warning', code: 'builtin-arity',
                    message: doc.signatures.join(' / ') + ' takes ' + want + ' argument' + (want === '1' ? '' : 's') + ', got ' + got + '. This raises a TypeError when it runs.',
                    start: callee.start, end: e.rparen
                });
            }
            for (const a of e.args) this.expr(a);
            return;
        }

        const target = this.resolve(callee, true);
        f.idTargets.set(callee, target);
        this.note(callee, target, { call: true });

        if (target.t === 'sym') {
            const sym = target.sym;
            const valueBound = this.isValueBinding(name);
            if (valueBound) {
                // A call to an enclosing nested proc (recursion) is the
                // one closure call whose arity the compiler knows.
                const enc = this.enclosingNested(name);
                if (enc && enc.params) this.checkArity(callee, e, name, arityOf(enc.params));
                if (enc) site.checked = true;
            } else if (sym.global) {
                if (sym.kind === 'proc') {
                    const want = this.topArity.get(name);
                    if (want !== undefined) {
                        site.checked = true;
                        this.globalCalls.push([sym, callee, e, want]);
                    }
                } else if (!f.rawMode) {
                    site.checked = true;
                    f.diagnostics.push({
                        severity: 'warning', code: 'call-before-alloc',
                        message: "'" + name + "' is a variable declared further down (line " + this.lineOf(sym.start) +
                            '). A call written above the `alloc` looks for a proc of that name and fails with an UndefinedIdentError. Move the `alloc` above this code.',
                        start: callee.start, end: callee.end
                    });
                }
            }
        } else if (target.t === 'unresolved' && !f.rawMode) {
            site.checked = true;
            f.diagnostics.push({
                severity: 'warning', code: 'undefined-name',
                message: "No proc or variable named '" + name + "' in this file." + this.suggest(name, true),
                start: callee.start, end: callee.end
            });
        }
        for (const a of e.args) this.expr(a);
    }

    private checkArity(callee: IdExpr, e: CallExpr, name: string, want: Arity): void {
        if (takes(want, e.args.length)) return;
        this.f.diagnostics.push({
            severity: 'error', code: 'arity',
            message: "SyntaxError: function '" + name + "' expects " + arityText(want) + ', got ' + e.args.length,
            start: callee.start, end: e.rparen
        });
    }

    /** `cc_is_value_binding`: declared so far, in any scope including the file's, or a top-level class. */
    private isValueBinding(name: string): boolean {
        if (this.lookupCompVar(name) !== undefined) return true;
        for (const s of this.scopes) {
            if (s.declared.has(name)) return true;
        }
        if (this.topClassNames.has(name)) return true;
        return false;
    }

    /** `cc_calls_builtin`: is there a proc or class of this name in reach, wherever it stands? */
    private hasOwnProc(name: string): boolean {
        return this.scopes.some((s) => {
            const kind = s.all.get(name)?.kind;
            return kind === 'proc' || kind === 'class';
        });
    }

    /** `cc_enclosing_nested_key`: an enclosing nested proc of that name, unless shadowed. */
    private enclosingNested(name: string): Sym | undefined {
        for (let i = this.nested.length - 1; i >= 0; i--) {
            const n = this.nested[i];
            if (n.name !== name) continue;
            for (let d = n.depth; d < this.scopes.length; d++) {
                if (this.scopes[d].declared.has(name)) return undefined;
            }
            return n.sym;
        }
        return undefined;
    }

    private checkBareName(e: IdExpr, target: Target): void {
        const f = this.f;
        if (f.rawMode) return;
        if (target.t === 'builtin' || target.t === 'raiser') {
            f.diagnostics.push({
                severity: 'warning', code: 'builtin-as-value',
                message: "'" + e.name + "' is a builtin and can only be called. To pass it around, wrap it in a proc.",
                start: e.start, end: e.end
            });
        } else if (target.t === 'unresolved') {
            f.diagnostics.push({
                severity: 'warning', code: 'undefined-name',
                message: "'" + e.name + "' is not defined in this file." + this.suggest(e.name, false),
                start: e.start, end: e.end
            });
        }
    }

    /** A near miss among the names in reach, for typos. */
    private suggest(name: string, wantCallable: boolean): string {
        if (Object.prototype.hasOwnProperty.call(FOREIGN_WORDS, name)) return ' ' + FOREIGN_WORDS[name];
        const candidates = new Set<string>();
        for (const s of this.scopes) for (const k of s.all.keys()) candidates.add(k);
        if (wantCallable) {
            for (const k of ['panic', 'raise']) candidates.add(k);
        }
        let best: string | undefined;
        let bestD = name.length <= 3 ? 1 : 2;
        const consider = (c: string): void => {
            if (c === name || Math.abs(c.length - name.length) > 2) return;
            const d = editDistance(name, c, bestD);
            if (d <= bestD && (best === undefined || d < bestD)) { best = c; bestD = d; }
        };
        for (const c of candidates) consider(c);
        if (best === undefined && wantCallable) {
            // Builtins only for calls, and only as a last resort.
            for (const c of BUILTIN_NAME_LIST) consider(c);
        }
        return best ? " Did you mean '" + best + "'?" : '';
    }

    // ---- Afterwards -----------------------------------------------------

    private finish(): void {
        const f = this.f;
        for (const [sym, callee, e, want] of this.globalCalls) {
            // After `f := memo(f)` a call means whatever the name holds.
            if (sym.writes === 0) this.checkArity(callee, e, sym.name, want);
        }
        for (const sym of f.symbols) {
            if (sym.reads > 0) continue;
            if (sym.name.startsWith('_')) continue;
            if (sym.kind === 'var' && !sym.global) {
                f.diagnostics.push({
                    severity: 'hint', code: 'unused', unnecessary: true,
                    message: "'" + sym.name + "' is declared but never read.",
                    start: sym.start, end: sym.end
                });
            } else if (sym.kind === 'proc' && !sym.global) {
                f.diagnostics.push({
                    severity: 'hint', code: 'unused', unnecessary: true,
                    message: "The nested proc '" + sym.name + "' is never used.",
                    start: sym.start, end: sym.end
                });
            } else if (sym.kind === 'import') {
                f.diagnostics.push({
                    severity: 'hint', code: 'unused', unnecessary: true,
                    message: "The import '" + sym.name + "' is never used.",
                    start: sym.declStart, end: sym.declEnd
                });
            }
        }
        f.diagnostics.sort((a, b) => a.start - b.start);
    }
}

const BUILTIN_NAME_LIST: string[] = [];
export function registerBuiltinNames(names: string[]): void {
    BUILTIN_NAME_LIST.length = 0;
    for (const n of names) BUILTIN_NAME_LIST.push(n);
}

function editDistance(a: string, b: string, max: number): number {
    const m = a.length;
    const n = b.length;
    if (Math.abs(m - n) > max) return max + 1;
    let prev = new Array<number>(n + 1);
    let cur = new Array<number>(n + 1);
    for (let j = 0; j <= n; j++) prev[j] = j;
    for (let i = 1; i <= m; i++) {
        cur[0] = i;
        let rowMin = cur[0];
        for (let j = 1; j <= n; j++) {
            const cost = a.charCodeAt(i - 1) === b.charCodeAt(j - 1) ? 0 : 1;
            cur[j] = Math.min(prev[j] + 1, cur[j - 1] + 1, prev[j - 1] + cost);
            if (i > 1 && j > 1 && a.charCodeAt(i - 1) === b.charCodeAt(j - 2) && a.charCodeAt(i - 2) === b.charCodeAt(j - 1)) {
                cur[j] = Math.min(cur[j], prev[j - 1]);
            }
            if (cur[j] < rowMin) rowMin = cur[j];
        }
        if (rowMin > max) return max + 1;
        [prev, cur] = [cur, prev];
    }
    return prev[n];
}

// ---- Doc comments -----------------------------------------------------------

/**
 * The comment written for a declaration: the `#` lines or the block
 * comment directly above it (no blank line between), or failing that a
 * comment at the end of its first line.
 */
export function docComment(f: FileAnalysis, node: { start: number; end: number; type?: string }): string | undefined {
    const { comments, lineStarts } = f.lex;
    if (comments.length === 0) return undefined;
    const text = f.text;
    const lineOf = (offset: number): number => {
        let lo = 0;
        let hi = lineStarts.length - 1;
        while (lo < hi) {
            const mid = (lo + hi + 1) >> 1;
            if (lineStarts[mid] <= offset) lo = mid; else hi = mid - 1;
        }
        return lo;
    };
    const ownLine = (c: Comment): boolean => text.slice(lineStarts[c.startLine], c.start).trim() === '';

    // Last comment that ends before the statement starts.
    let lo = 0;
    let hi = comments.length - 1;
    let idx = -1;
    while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        if (comments[mid].end <= node.start) { idx = mid; lo = mid + 1; } else { hi = mid - 1; }
    }
    const stmtLine = lineOf(node.start);
    const picked: Comment[] = [];
    let expect = stmtLine - 1;
    for (let i = idx; i >= 0; i--) {
        const c = comments[i];
        if (c.endLine !== expect || !ownLine(c)) break;
        if (c.block) {
            // A block comment and the code after it on the same line do not count.
            if (picked.length === 0) picked.unshift(c);
            break;
        }
        picked.unshift(c);
        expect = c.startLine - 1;
    }
    if (picked.length > 0) {
        const cleaned = cleanDoc(picked.map((c) => text.slice(c.start, c.end)), picked[0].block);
        if (cleaned) return cleaned;
    }

    // `alloc limit := 10   # the most we will try`
    if (node.type === 'decl' || node.type === 'destr_decl' || node.type === 'field') {
        const line = lineOf(node.start);
        if (lineOf(node.end) === line) {
            for (let i = idx + 1; i < comments.length; i++) {
                const c = comments[i];
                if (c.startLine > line) break;
                if (c.startLine === line && c.start >= node.end && !c.block) {
                    return cleanDoc([text.slice(c.start, c.end)], false);
                }
            }
        }
    }
    return undefined;
}

function cleanDoc(parts: string[], block: boolean): string | undefined {
    let lines: string[];
    if (block) {
        let body = parts[0];
        body = body.replace(/^\/\*+/, '').replace(/\*+\/$/, '');
        lines = body.split(/\r?\n/).map((l) => l.replace(/^\s*\*(?!\/) ?/, ''));
        // A block written without leading stars keeps its own indentation.
        const indents = lines.filter((l) => l.trim() !== '').map((l) => /^\s*/.exec(l)![0].length);
        const cut = indents.length > 0 ? Math.min(...indents) : 0;
        lines = lines.map((l) => l.slice(Math.min(cut, l.length)));
    } else {
        lines = parts.map((l) => l.replace(/^#+ ?/, ''));
    }
    const kept: string[] = [];
    for (let raw of lines) {
        raw = raw.replace(/\s+$/, '');
        const t = raw.trim();
        // Rulers and section banners are decoration, not documentation.
        if (/^[=\-~*_#]{3,}$/.test(t)) continue;
        if (/^[=\-~]{2,}.*[=\-~]{2,}$/.test(t)) continue;
        let m = /^@param\s+(?:\{[^}]*\}\s*)?([A-Za-z_][A-Za-z0-9_]*)\s*-?\s*(.*)$/.exec(t);
        if (m) {
            kept.push('- `' + m[1] + '`' + (m[2] ? ': ' + m[2] : ''));
            continue;
        }
        m = /^@returns?\s+(?:\{[^}]*\}\s*)?(.*)$/.exec(t);
        if (m) {
            kept.push('', '**Returns** ' + m[1]);
            continue;
        }
        m = /^@(throws|raises)\s+(.*)$/.exec(t);
        if (m) {
            kept.push('', '**Raises** ' + m[2]);
            continue;
        }
        kept.push(raw);
    }
    while (kept.length > 0 && kept[0].trim() === '') kept.shift();
    while (kept.length > 0 && kept[kept.length - 1].trim() === '') kept.pop();
    if (kept.length === 0) return undefined;
    return kept.join('\n');
}
