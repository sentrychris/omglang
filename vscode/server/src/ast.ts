// AST of an OMG program, as the language server sees it. The shapes
// follow the tagged lists `compiler.omg` builds, with source offsets
// added to every node and every name.

export interface Span {
    start: number;
    end: number;
}

export interface Name extends Span {
    name: string;
    /** What is written behind it: `x: Int`. */
    typ?: TypeRef;
    /** What a parameter is when a call leaves it out: `n := 10`. */
    value?: Expr;
    /** That value as it is written, on one line. */
    valueText?: string;
}

/** How many arguments a proc takes. */
export interface Arity { least: number; most: number }

export function arityOf(params: Name[] | undefined): Arity {
    const all = params ?? [];
    return { least: all.filter((p) => !p.value).length, most: all.length };
}

export function takes(a: Arity, got: number): boolean {
    return a.least <= got && got <= a.most;
}

/** `2 arguments`, `1 to 3 arguments` */
export function arityText(a: Arity): string {
    const range = a.least === a.most ? String(a.most) : a.least + ' to ' + a.most;
    return range + ' argument' + (range === '1' ? '' : 's');
}

/** A type as it is written: `Int`, `[String]?`, `zoo.Dog | None`. */
export interface TypeRef extends Span {
    /** The types it may be. More than one when there is a `|`. */
    parts: TypePart[];
}

export interface TypePart extends Span {
    /** The kind for `Int` and the like, `List` and `Dict` for `[T]` and `{T}`, and undefined for a class. */
    kind?: string;
    /** For a class: `Dog` or `zoo.Dog`. */
    cls?: Expr;
    /** What the items of a list or the values of a dict are. */
    inner?: TypeRef;
    /** There is a `?` behind it. */
    optional: boolean;
}

export function typeText(t: TypeRef): string {
    return t.parts.map((p) => {
        let text = p.kind ?? '';
        if (p.inner) text = p.kind === 'List' ? '[' + typeText(p.inner) + ']' : '{' + typeText(p.inner) + '}';
        if (p.cls?.type === 'id') text = p.cls.name;
        if (p.cls?.type === 'dot') text = (p.cls.obj.type === 'id' ? p.cls.obj.name : '') + '.' + p.cls.attr.name;
        return text + (p.optional ? '?' : '');
    }).join(' | ');
}

export type Expr =
    | NumExpr | StrExpr | FStrExpr | BoolExpr | NoneExpr | IdExpr | SelfExpr | SuperCallExpr
    | ListExpr | ListCompExpr | DictExpr | DictCompExpr | SpreadExpr
    | IndexExpr | SliceExpr | DotExpr | CallExpr | UnaryExpr | BinExpr | RangeExpr
    | TernaryExpr | CoalesceExpr | AnonFuncExpr;

export interface NumExpr extends Span { type: 'num'; float: boolean; text: string; value?: bigint }
export interface StrExpr extends Span { type: 'str'; value: string }
export interface FStrExpr extends Span { type: 'fstr'; parts: Expr[] }
export interface BoolExpr extends Span { type: 'bool'; value: boolean }
export interface NoneExpr extends Span { type: 'none' }
export interface IdExpr extends Span { type: 'id'; name: string }
export interface SelfExpr extends Span { type: 'self'; line: number }
export interface SuperCallExpr extends Span {
    type: 'super_call';
    method: Name;
    args: Expr[];
    lparen: number;
    rparen: number;
    line: number;
}
export interface SpreadExpr extends Span { type: 'spread'; expr: Expr }
export interface ListExpr extends Span { type: 'list'; elems: Expr[] }
export interface ListCompExpr extends Span {
    type: 'list_comp';
    elem: Expr;
    name: ForTarget;
    name2?: ForTarget | null;
    iter: Expr;
    cond: Expr | null;
}
export interface DictPair { spread?: false; key: Name; quoted: boolean; value: Expr }
export interface DictSpread extends Span { spread: true; expr: Expr }
export type DictEntry = DictPair | DictSpread;
export interface DictExpr extends Span { type: 'dict'; pairs: DictEntry[] }
export interface DictCompExpr extends Span {
    type: 'dict_comp';
    key: Expr;
    value: Expr;
    name: ForTarget;
    name2?: ForTarget | null;
    iter: Expr;
    cond: Expr | null;
}
export interface IndexExpr extends Span { type: 'index'; obj: Expr; index: Expr }
export interface SliceExpr extends Span { type: 'slice'; obj: Expr; from: Expr | null; to: Expr | null; step?: Expr | null }
export interface DotExpr extends Span { type: 'dot'; obj: Expr; attr: Name }
export interface CallExpr extends Span {
    type: 'call';
    callee: Expr;
    args: Expr[];
    lparen: number;
    /** Offset just past the `)`. */
    rparen: number;
    /** Compiler line of the `(`. */
    line: number;
}
export interface UnaryExpr extends Span { type: 'unary'; op: 'not' | 'neg' | 'plus' | 'bnot'; operand: Expr }
export interface BinExpr extends Span { type: 'bin'; op: string; left: Expr; right: Expr }
export interface RangeExpr extends Span { type: 'range'; from: Expr; to: Expr; inclusive: boolean }
export interface TernaryExpr extends Span { type: 'ternary'; cond: Expr; then: Expr; otherwise: Expr }
export interface CoalesceExpr extends Span { type: 'coalesce'; left: Expr; right: Expr }
export interface AnonFuncExpr extends Span {
    type: 'anon_func';
    params: Name[];
    result?: TypeRef;
    body: Block;
    headEnd: number;
    line: number;
}

export type DestrPatternItem =
    | { type: 'id'; name: Name }
    | DestrPattern;

export interface DestrPattern extends Span {
    type: 'pattern';
    items: DestrPatternItem[];
}

export type ForTarget = Name | DestrPattern;

export function isDestrPattern(t: ForTarget): t is DestrPattern {
    return (t as DestrPattern).type === 'pattern';
}

export interface ClassField extends Span {
    type: 'field';
    name: Name;
    init: Expr;
    isStatic: boolean;
    line: number;
}

export interface ClassMethod extends Span {
    type: 'method';
    name: Name;
    params: Name[];
    result?: TypeRef;
    body: Block;
    headEnd: number;
    isStatic: boolean;
    line: number;
}

export function isClassMethod(m: ClassField | ClassMethod): m is ClassMethod {
    return m.type === 'method';
}

export interface MatchArm extends Span {
    patterns: Expr[];
    body: Block;
    line: number;
}

export type Stmt =
    | DeclStmt | DestrDeclStmt | AssignStmt | DestrAssignStmt | AttrAssignStmt | IndexAssignStmt | ExprStmt
    | EmitStmt | FactsStmt | ImportStmt | IfStmt | MatchStmt | LoopStmt | ForStmt
    | BreakStmt | ContinueStmt | FuncStmt | ClassStmt | ReturnStmt | TryStmt;

export interface StmtBase extends Span {
    /** Compiler line of the statement's first token. */
    line: number;
}

export interface Block extends Span {
    stmts: Stmt[];
    /** False when the closing `}` was never found. */
    closed: boolean;
}

export interface DeclStmt extends StmtBase { type: 'decl'; name: Name; init: Expr }
export interface DestrDeclStmt extends StmtBase { type: 'destr_decl'; pattern: DestrPattern; init: Expr }
export interface AssignStmt extends StmtBase { type: 'assign'; name: Name; value: Expr; augOp?: string }
export interface DestrAssignStmt extends StmtBase { type: 'destr_assign'; pattern: DestrPattern; value: Expr }
export interface AttrAssignStmt extends StmtBase { type: 'attr_assign'; obj: Expr; attr: Name; value: Expr; augOp?: string }
export interface IndexAssignStmt extends StmtBase { type: 'index_assign'; obj: Expr; index: Expr; value: Expr; augOp?: string }
export interface ExprStmt extends StmtBase { type: 'expr'; expr: Expr }
export interface EmitStmt extends StmtBase { type: 'emit'; expr: Expr }
export interface FactsStmt extends StmtBase { type: 'facts'; expr: Expr }
export interface ImportStmt extends StmtBase { type: 'import'; path: string; pathSpan: Span; alias: Name }
export interface IfStmt extends StmtBase {
    type: 'if';
    cond: Expr;
    then: Block;
    /** An `elif` is an IfStmt here; a plain `else` is a Block. */
    otherwise: IfStmt | Block | null;
    isElif: boolean;
}
export interface MatchStmt extends StmtBase {
    type: 'match';
    subject: Expr;
    arms: MatchArm[];
    otherwise: Block | null;
    closed: boolean;
}
export interface LoopStmt extends StmtBase { type: 'loop'; cond: Expr; body: Block }
export interface ForStmt extends StmtBase { type: 'for'; name: ForTarget; name2?: ForTarget | null; iter: Expr; body: Block }
export interface BreakStmt extends StmtBase { type: 'break' }
export interface ContinueStmt extends StmtBase { type: 'continue' }
export interface FuncStmt extends StmtBase { type: 'func'; name: Name; params: Name[]; result?: TypeRef; body: Block; headEnd: number }
export interface ClassStmt extends StmtBase {
    type: 'class';
    name: Name;
    parent: Expr | null;
    instFields: ClassField[];
    staticFields: ClassField[];
    instMethods: ClassMethod[];
    staticMethods: ClassMethod[];
    members: (ClassField | ClassMethod)[];
    closed: boolean;
}
export interface ReturnStmt extends StmtBase { type: 'return'; expr: Expr; implicit?: boolean }
/** `except name: Kind | Kind { ... }`. Without kinds it takes every error. */
export interface ExceptClause { name: Name | null; kinds: Name[]; body: Block }
export interface TryStmt extends StmtBase { type: 'try'; body: Block; handlers: ExceptClause[]; finallyBody: Block | null; deferred?: boolean }

export function isBlock(n: IfStmt | Block): n is Block {
    return (n as Block).stmts !== undefined;
}
