// The OMG parser, ported from `parse_program` and friends in
// src/compiler.omg. Same grammar, same error messages.
//
// The compiler stops at the first error. An editor is looking at a file
// that is wrong most of the time (someone is typing in it), so this one
// notes the error, skips to the next line and carries on, to keep the
// rest of the file understood. Only the first error is the compiler's;
// the ones after it are kept apart, since they are often its echo.

import {
    AnonFuncExpr, Block, CallExpr, ClassField, ClassMethod, ClassStmt, DestrPattern, DestrPatternItem,
    DictCompExpr, DictEntry, ExceptClause, Expr, ForTarget, FuncStmt, IfStmt, MatchArm, Name, Stmt, TypePart, TypeRef
} from './ast';
import { LexResult, SyntaxIssue, TokKind, Token, tokenize } from './lexer';

const DESCRIPTIONS: Partial<Record<TokKind, string>> = {
    NUM: 'number', FNUM: 'float', STR: 'string', FSTR: 'f-string', ID: 'identifier',
    TRUE: 'true', FALSE: 'false', NONE: 'none', IF: 'if', ELIF: 'elif', ELSE: 'else',
    LOOP: 'loop', BREAK: 'break', EMIT: 'emit', IMPORT: 'import',
    FOR: 'for', IN: 'in', CONTINUE: 'continue', NOT: 'not',
    AS: 'as', FACTS: 'facts', FUNC: 'proc', RETURN: 'return',
    AND: 'and', OR: 'or', ALLOC: 'alloc', TRY: 'try', EXCEPT: 'except', FINALLY: 'finally',
    MATCH: 'match', CASE: 'case',
    CLASS: 'class', EXTENDS: 'extends', SUPER: 'super', SELF: 'self', STATIC: 'static', IS: 'is',
    ASSIGN: ':=',
    PLUS_ASSIGN: '+=', MINUS_ASSIGN: '-=', STAR_ASSIGN: '*=', SLASH_ASSIGN: '/=',
    DSLASH_ASSIGN: '//=', PERCENT_ASSIGN: '%=', AMP_ASSIGN: '&=', PIPE_ASSIGN: '|=',
    CARET_ASSIGN: '^=', SHL_ASSIGN: '<<=', SHR_ASSIGN: '>>=',
    LBRACE: '{', RBRACE: '}', LPAREN: '(', RPAREN: ')',
    LBRACK: '[', RBRACK: ']', COMMA: ',', DOT: '.', DOTDOT: '..', DOTDOTEQ: '..=',
    COLON: ':', QUESTION: '?', QQ: '??', PIPE_GT: '|>',
    PLUS: '+', MINUS: '-', STAR: '*', STARSTAR: '**', PERCENT: '%', SLASH: '/',
    DSLASH: '//', SHL: '<<', SHR: '>>', AMP: '&', PIPE: '|',
    CARET: '^', TILDE: '~', GE: '>=', LE: '<=', EQ: '==', NE: '!=',
    GT: '>', LT: '<', NL: 'newline', EOF: '<eof>'
};

export function describeToken(kind: TokKind): string {
    return DESCRIPTIONS[kind] ?? kind;
}

/** The kinds of errors that the runtimes raise. */
export const ERROR_KINDS: ReadonlySet<string> = new Set([
    'RuntimeError', 'SyntaxError', 'TypeError', 'ValueError', 'IndexError', 'KeyError', 'ZeroDivisionError',
    'AssertionError', 'UndefinedIdentError', 'FrozenWriteError', 'ModuleImportError',
    'FileError', 'NetError', 'ProcessError', 'SystemError'
]);

/** What can stand behind `defer`, and what the compiler refuses there. */
const DEFER_START: ReadonlySet<TokKind> = new Set<TokKind>([
    'ID', 'LBRACE', 'EMIT', 'FACTS', 'IF', 'MATCH', 'LOOP', 'FOR', 'TRY', 'SELF', 'SUPER'
]);
const DEFER_NOT: ReadonlySet<TokKind> = new Set<TokKind>(['ALLOC', 'FUNC', 'CLASS', 'IMPORT', 'RETURN', 'BREAK', 'CONTINUE']);

class ParseFail {
    constructor(public message: string, public index: number, public hint?: string) {}
}

export interface ParseResult {
    stmts: Stmt[];
    /** Every syntax error met, in source order. The first is the compiler's. */
    errors: SyntaxIssue[];
}

const CMP_OPS: Partial<Record<TokKind, string>> = {
    EQ: 'eq', NE: 'ne', LT: 'lt', LE: 'le', GT: 'gt', GE: 'ge'
};
const SHIFT_OPS: Partial<Record<TokKind, string>> = { SHL: 'shl', SHR: 'shr' };
const ADD_OPS: Partial<Record<TokKind, string>> = { PLUS: 'add', MINUS: 'sub' };
const MUL_OPS: Partial<Record<TokKind, string>> = {
    STAR: 'mul', SLASH: 'div', DSLASH: 'floor_div', PERCENT: 'mod'
};
const AUG_OPS: Partial<Record<TokKind, string>> = {
    PLUS_ASSIGN: 'add', MINUS_ASSIGN: 'sub', STAR_ASSIGN: 'mul', SLASH_ASSIGN: 'div',
    DSLASH_ASSIGN: 'floor_div', PERCENT_ASSIGN: 'mod', AMP_ASSIGN: 'band', PIPE_ASSIGN: 'bor',
    CARET_ASSIGN: 'bxor', SHL_ASSIGN: 'shl', SHR_ASSIGN: 'shr'
};

type R<T> = [T, number];

/** The names of the kinds of value in a type. Any other name is a class. */
export const TYPE_KINDS = ['None', 'Bool', 'Int', 'Float', 'String', 'List', 'Bytes', 'Dict', 'Proc', 'Any'];

export function parse(lex: LexResult): ParseResult {
    const res = runParser(lex.tokens, 'program');
    return { stmts: res.stmts, errors: res.errors };
}

/** Behind one of these a `(` calls something. Anywhere else it holds an expression. */
const CALLED: Partial<Record<TokKind, true>> = {
    ID: true, RPAREN: true, RBRACK: true, RBRACE: true, FUNC: true, STR: true, FSTR: true, SELF: true
};

/** What cannot stand directly between such parentheses: then the `)` has been forgotten. */
const NOT_IN_PARENS: Partial<Record<TokKind, true>> = {
    ALLOC: true, EMIT: true, LOOP: true, BREAK: true, CONTINUE: true, RETURN: true, IMPORT: true, FACTS: true,
    IF: true, ELIF: true, ELSE: true, FOR: true, TRY: true, EXCEPT: true, FINALLY: true, MATCH: true, CASE: true,
    CLASS: true, ASSIGN: true, PLUS_ASSIGN: true, MINUS_ASSIGN: true, STAR_ASSIGN: true, SLASH_ASSIGN: true,
    DSLASH_ASSIGN: true, PERCENT_ASSIGN: true, AMP_ASSIGN: true, PIPE_ASSIGN: true, CARET_ASSIGN: true,
    SHL_ASSIGN: true, SHR_ASSIGN: true
};

const OPENED_BY: Partial<Record<TokKind, TokKind>> = { RPAREN: 'LPAREN', RBRACK: 'LBRACK', RBRACE: 'LBRACE' };

/**
 * The tokens without the line ends inside of parentheses that hold an
 * expression, as `join_lines` in src/compiler.omg does it. Where a `)` is
 * missing they stay, so that the error is in the line where it belongs.
 */
function joinLines(toks: Token[]): Token[] {
    const drop: number[] = [];
    const open: { kind: TokKind; expression: boolean; from: number }[] = [];
    let within = false;
    let before: TokKind | undefined;
    for (let i = 0; i < toks.length; i++) {
        const k = toks[i].kind;
        if (k === 'NL') {
            if (within) drop.push(i);
        } else if (k === 'LPAREN' || k === 'LBRACK' || k === 'LBRACE') {
            within = k === 'LPAREN' && !(before && CALLED[before]);
            open.push({ kind: k, expression: within, from: drop.length });
        } else if (OPENED_BY[k]) {
            for (let last = open.pop(); last; last = open.pop()) {
                if (last.kind === OPENED_BY[k]) break;
                if (last.expression) drop.length = last.from;
            }
            within = open.length > 0 && open[open.length - 1].expression;
        } else if (within && NOT_IN_PARENS[k]) {
            drop.length = open[open.length - 1].from;
            open[open.length - 1].expression = false;
            within = false;
        }
        before = k;
    }
    const never = open.find((o) => o.expression);
    if (never) drop.length = never.from;
    if (drop.length === 0) return toks;
    const gone = new Set(drop);
    return toks.filter((_, i) => !gone.has(i));
}

function runParser(all: Token[], mode: 'program' | 'expr'): { stmts: Stmt[]; expr?: Expr; errors: SyntaxIssue[] } {
    const toks = joinLines(all);
    const errors: SyntaxIssue[] = [];
    // `{` that an error made us step over: their `}` will turn up later
    // and must not close a block they never opened.
    let strayCloses = 0;

    const kind = (i: number): TokKind => toks[Math.min(i, toks.length - 1)].kind;
    const tok = (i: number): Token => toks[Math.min(i, toks.length - 1)];

    function fail(message: string, i: number, hint?: string): never {
        throw new ParseFail(message, i, hint);
    }

    function skipNewlines(i: number): number {
        while (kind(i) === 'NL') i++;
        return i;
    }

    /** The operand behind an operator, which may stand in the next line. A statement there is none. */
    function skipToOperand(i: number): number {
        const j = skipNewlines(i);
        if (j !== i && (NOT_IN_PARENS[kind(j)] || kind(j) === 'RBRACE' || kind(j) === 'EOF')) return i;
        return j;
    }

    function expect(k: TokKind, i: number): number {
        if (kind(i) !== k) {
            fail("Expected '" + describeToken(k) + "' but got '" + describeToken(kind(i)) + "'", i, expectHint(k, i));
        }
        return i + 1;
    }

    function expectHint(want: TokKind, i: number): string | undefined {
        const got = kind(i);
        if (want === 'LBRACE') {
            if (got === 'NL') return 'The `{` has to be on the same line.';
            if (got === 'COLON') return 'Blocks are wrapped in `{ }`, not opened with `:`.';
        }
        if (want === 'RBRACK' && got !== 'COLON') return 'Separate list elements with commas.';
        if (want === 'RBRACK' && got === 'COLON') return 'Slices take at most two colons: `xs[start:end:step]`.';
        if (want === 'RBRACE') return 'Separate dict entries with commas.';
        if (want === 'RPAREN' && got !== 'NL' && got !== 'EOF') return 'Separate arguments with commas.';
        if (want === 'ASSIGN') return 'Declare a variable with `alloc name := value`.';
        if (want === 'EXCEPT') return 'A `try` block needs an `except` or `finally` block after its `}`.';
        if (want === 'AS') return 'Imports are written `import "file.omg" as name`.';
        if (want === 'IN') return 'Write `for item in sequence { ... }`.';
        return undefined;
    }

    function unexpected(i: number): never {
        const k = kind(i);
        let hint: string | undefined;
        const prev = i > 0 ? kind(i - 1) : 'NL';
        if (k === 'AMP' && prev === 'AMP') {
            hint = 'Use `and`.';
        } else if (k === 'PIPE' && prev === 'PIPE') {
            hint = 'Use `or`.';
        } else if (k === 'ELSE' || k === 'ELIF') {
            hint = '`' + describeToken(k) + '` only follows the `}` of an `if` block.';
        } else if (k === 'CASE') {
            hint = '`case` can only be used inside a `match` statement.';
        } else if (k === 'EXCEPT') {
            hint = '`except` only follows the `}` of a `try` block.';
        } else if (k === 'FINALLY') {
            hint = '`finally` only follows the `}` of a `try` or `except` block.';
        } else if (k === 'EXTENDS') {
            hint = '`extends` is used in a class header: `class Sub extends Base { ... }`.';
        } else if (k === 'STATIC') {
            hint = '`static` can only be used inside a `class` body.';
        } else if (k === 'IS') {
            hint = '`is` tests whether a value is an instance of a class: `x is MyClass`.';
        } else if (k === 'ASSIGN' || AUG_OPS[k]) {
            hint = 'Only a name, `name.key` or `name[index]` can be assigned to.';
        } else if (k === 'RBRACE') {
            hint = 'There is no open `{` for this `}`.';
        } else if (k === 'NUM' || k === 'FNUM' || k === 'STR' || k === 'FSTR' || k === 'LPAREN' || k === 'MINUS') {
            if (atStatementStart(i)) hint = 'A statement starts with a keyword or a name. To print a value, use `emit`.';
        } else if (k === 'EOF') {
            hint = 'The file ends in the middle of something. Check for a missing `}`.';
        }
        fail("Unexpected token '" + describeToken(k) + "'", i, hint);
    }

    function atStatementStart(i: number): boolean {
        if (i === 0) return true;
        const p = kind(i - 1);
        return p === 'NL' || p === 'LBRACE' || p === 'RBRACE';
    }

    // ---- Expressions ----------------------------------------------------

    function parseExpr(i: number): R<Expr> {
        const [cond, j] = parseCoalesce(i);
        if (kind(j) === 'QUESTION') {
            const [thenExpr, tEnd] = parseExpr(skipNewlines(j + 1));
            const colonNext = expect('COLON', skipNewlines(tEnd));
            const [elseExpr, eEnd] = parseExpr(skipNewlines(colonNext));
            return [{ type: 'ternary', cond, then: thenExpr, otherwise: elseExpr, start: cond.start, end: elseExpr.end }, eEnd];
        }
        return [cond, j];
    }

    function parseCoalesce(i: number): R<Expr> {
        let [left, j] = parsePipe(i);
        while (kind(j) === 'QQ') {
            const [right, k] = parsePipe(skipNewlines(j + 1));
            left = { type: 'coalesce', left, right, start: left.start, end: right.end };
            j = k;
        }
        return [left, j];
    }

    function parsePipeTail(r: R<Expr>): R<Expr> {
        let [left, j] = r;
        while (kind(j) === 'PIPE_GT') {
            const pipeLine = tok(j).line;
            const [rhs, next] = parseOr(skipNewlines(j + 1));
            if (rhs.type === 'call') {
                left = {
                    type: 'call',
                    callee: rhs.callee,
                    args: [left, ...rhs.args],
                    lparen: rhs.lparen,
                    rparen: rhs.rparen,
                    line: pipeLine,
                    start: left.start,
                    end: rhs.end
                };
            } else {
                left = {
                    type: 'call',
                    callee: rhs,
                    args: [left],
                    lparen: rhs.end,
                    rparen: rhs.end,
                    line: pipeLine,
                    start: left.start,
                    end: rhs.end
                };
            }
            j = next;
        }
        return [left, j];
    }

    function parsePipe(i: number): R<Expr> {
        return parsePipeTail(parseOr(i));
    }

    function binary(
        i: number,
        next: (i: number) => R<Expr>,
        opOf: (k: TokKind) => string | undefined
    ): R<Expr> {
        let [left, j] = next(i);
        for (;;) {
            const op = opOf(kind(j));
            if (!op) return [left, j];
            const [right, k] = next(skipToOperand(j + 1));
            left = { type: 'bin', op, left, right, start: left.start, end: right.end };
            j = k;
        }
    }

    function parseOr(i: number): R<Expr> {
        return binary(i, parseAnd, (k) => (k === 'OR' ? 'or' : undefined));
    }

    function parseAnd(i: number): R<Expr> {
        return binary(i, parseNot, (k) => (k === 'AND' ? 'and' : undefined));
    }

    function parseNot(i: number): R<Expr> {
        if (kind(i) === 'NOT') {
            const [operand, j] = parseNot(i + 1);
            return [{ type: 'unary', op: 'not', operand, start: tok(i).start, end: operand.end }, j];
        }
        return parseCmp(i);
    }

    function parseCmp(i: number): R<Expr> {
        let [left, j] = parseRange(i);
        for (;;) {
            const k = kind(j);
            if (k === 'IN') {
                const [right, next] = parseRange(skipToOperand(j + 1));
                left = { type: 'bin', op: 'in', left, right, start: left.start, end: right.end };
                j = next;
            } else if (k === 'NOT' && kind(j + 1) === 'IN') {
                const [right, next] = parseRange(skipToOperand(j + 2));
                left = { type: 'bin', op: 'not_in', left, right, start: left.start, end: right.end };
                j = next;
            } else if (k === 'IS') {
                if (kind(j + 1) === 'NOT') {
                    const [right, next] = parseRange(skipToOperand(j + 2));
                    left = { type: 'bin', op: 'is_not', left, right, start: left.start, end: right.end };
                    j = next;
                } else {
                    const [right, next] = parseRange(skipToOperand(j + 1));
                    left = { type: 'bin', op: 'is', left, right, start: left.start, end: right.end };
                    j = next;
                }
            } else {
                const op = CMP_OPS[k];
                if (!op) return [left, j];
                const [right, next] = parseRange(skipToOperand(j + 1));
                left = { type: 'bin', op, left, right, start: left.start, end: right.end };
                j = next;
            }
        }
    }

    function parseRange(i: number): R<Expr> {
        const [from, j] = parseBor(i);
        const k = kind(j);
        if (k === 'DOTDOT' || k === 'DOTDOTEQ') {
            const inclusive = k === 'DOTDOTEQ';
            const [to, next] = parseBor(skipToOperand(j + 1));
            const nk = kind(next);
            if (nk === 'DOTDOT' || nk === 'DOTDOTEQ') {
                fail('Range expressions cannot be chained', next, 'A range has one start and one end: `a..b` or `a..=b`.');
            }
            return [{ type: 'range', from, to, inclusive, start: from.start, end: to.end }, next];
        }
        return [from, j];
    }

    function parseBor(i: number): R<Expr> {
        return binary(i, parseBxor, (k) => (k === 'PIPE' ? 'bor' : undefined));
    }

    function parseBxor(i: number): R<Expr> {
        return binary(i, parseBand, (k) => (k === 'CARET' ? 'bxor' : undefined));
    }

    function parseBand(i: number): R<Expr> {
        return binary(i, parseShift, (k) => (k === 'AMP' ? 'band' : undefined));
    }

    function parseShift(i: number): R<Expr> {
        return binary(i, parseAdd, (k) => SHIFT_OPS[k]);
    }

    function parseAdd(i: number): R<Expr> {
        return binary(i, parseMul, (k) => ADD_OPS[k]);
    }

    function parseMul(i: number): R<Expr> {
        return binary(i, parseUnary, (k) => MUL_OPS[k]);
    }

    function parseUnary(i: number): R<Expr> {
        const k = kind(i);
        if (k === 'TILDE' || k === 'MINUS' || k === 'PLUS') {
            const [operand, j] = parseUnary(i + 1);
            const op = k === 'TILDE' ? 'bnot' : k === 'MINUS' ? 'neg' : 'plus';
            return [{ type: 'unary', op, operand, start: tok(i).start, end: operand.end }, j];
        }
        return parsePower(i);
    }

    function parsePower(i: number): R<Expr> {
        const [left, j] = parsePostfix(i);
        if (kind(j) === 'STARSTAR') {
            const [right, next] = parseUnary(skipToOperand(j + 1));
            return [{ type: 'bin', op: 'pow', left, right, start: left.start, end: right.end }, next];
        }
        return [left, j];
    }

    /** The parameters of a proc and, behind them, what it returns. */
    function parseParams(i: number): { params: Name[]; result?: TypeRef; headEnd: number; next: number } {
        let j = expect('LPAREN', i);
        j = skipNewlines(j);
        const params: Name[] = [];
        while (kind(j) !== 'RPAREN') {
            if (kind(j) !== 'ID') fail('Expected parameter name', j);
            const at = j;
            const param = name(j);
            params.push(param);
            j = skipNewlines(j + 1);
            if (kind(j) === 'COLON') {
                const [typ, next] = parseType(skipNewlines(j + 1));
                param.typ = typ;
                j = skipNewlines(next);
            }
            if (kind(j) === 'ASSIGN') {
                const [value, next] = parseExpr(skipNewlines(j + 1));
                param.value = value;
                j = skipNewlines(next);
            } else if (params.length > 1 && params[params.length - 2].value) {
                fail("'" + param.name + "' needs a default value too, as a parameter before it has one", at);
            }
            if (kind(j) !== 'COMMA') break;
            j = skipNewlines(j + 1);
        }
        j = expect('RPAREN', j);
        let result: TypeRef | undefined;
        if (kind(j) === 'COLON') [result, j] = parseType(j + 1);
        return { params, result, headEnd: tok(j - 1).end, next: j };
    }

    function parseType(i: number): R<TypeRef> {
        const [first, next] = parseTypePart(i);
        const parts = [first];
        let j = next;
        while (kind(j) === 'PIPE') {
            const [part, e] = parseTypePart(skipNewlines(j + 1));
            parts.push(part);
            j = e;
        }
        return [{ parts, start: first.start, end: tok(j - 1).end }, j];
    }

    function parseTypePart(i: number): R<TypePart> {
        const k = kind(i);
        const t = tok(i);
        const part: TypePart = { optional: false, start: t.start, end: t.end };
        let j = i + 1;
        if (k === 'LBRACK' || k === 'LBRACE') {
            const [inner, next] = parseType(skipNewlines(j));
            j = expect(k === 'LBRACK' ? 'RBRACK' : 'RBRACE', skipNewlines(next));
            part.kind = k === 'LBRACK' ? 'List' : 'Dict';
            part.inner = inner;
        } else if (k === 'ID') {
            if (kind(j) === 'DOT') {
                if (kind(j + 1) !== 'ID') fail("Expected the name of a class after '.'", j + 1);
                const attr = name(j + 1);
                part.cls = {
                    type: 'dot', obj: { type: 'id', name: t.text, start: t.start, end: t.end }, attr,
                    start: t.start, end: attr.end
                };
                j += 2;
            } else if (TYPE_KINDS.includes(t.text)) {
                part.kind = t.text;
            } else {
                part.cls = { type: 'id', name: t.text, start: t.start, end: t.end };
            }
        } else if (k === 'NONE' || k === 'FUNC') {
            const [wrong, right] = k === 'NONE' ? ['none', 'None'] : ['proc', 'Proc'];
            fail("There is no type '" + wrong + "'. It is called '" + right + "'", i);
        } else {
            fail('Expected a type', i);
        }
        if (kind(j) === 'QUESTION') {
            part.optional = true;
            j++;
        }
        part.end = tok(j - 1).end;
        return [part, j];
    }

    function noFieldType(i: number): void {
        if (kind(i) === 'COLON') {
            fail('The fields of a class cannot have types, only variables, parameters and results', i);
        }
    }

    function parsePostfix(i: number): R<Expr> {
        let [node, j] = parsePrimary(i);
        for (;;) {
            const k = kind(j);
            if (k === 'LPAREN') {
                const lparen = tok(j);
                let p = skipNewlines(j + 1);
                const args: Expr[] = [];
                if (kind(p) !== 'RPAREN') {
                    let a = parseExpr(p);
                    args.push(a[0]);
                    p = skipNewlines(a[1]);
                    while (kind(p) === 'COMMA') {
                        p = skipNewlines(p + 1);
                        if (kind(p) === 'RPAREN') break;
                        a = parseExpr(p);
                        args.push(a[0]);
                        p = skipNewlines(a[1]);
                    }
                }
                p = expect('RPAREN', p);
                const call: CallExpr = {
                    type: 'call', callee: node, args,
                    lparen: lparen.start, rparen: tok(p - 1).end, line: lparen.line,
                    start: node.start, end: tok(p - 1).end
                };
                node = call;
                j = p;
            } else if (k === 'LBRACK') {
                let p = j + 1;
                let hasStart = false;
                let startExpr: Expr | null = null;
                if (kind(p) !== 'COLON') {
                    const sr = parseExpr(p);
                    startExpr = sr[0];
                    hasStart = true;
                    p = sr[1];
                }
                if (kind(p) === 'COLON') {
                    p++;
                    let endExpr: Expr | null = null;
                    if (kind(p) !== 'COLON' && kind(p) !== 'RBRACK') {
                        const er = parseExpr(p);
                        endExpr = er[0];
                        p = er[1];
                    }
                    if (kind(p) === 'COLON') {
                        p++;
                        let stepExpr: Expr | null = null;
                        if (kind(p) !== 'RBRACK') {
                            const str = parseExpr(p);
                            stepExpr = str[0];
                            p = str[1];
                        }
                        p = expect('RBRACK', p);
                        node = {
                            type: 'slice', obj: node,
                            from: hasStart ? startExpr : null, to: endExpr, step: stepExpr,
                            start: node.start, end: tok(p - 1).end
                        };
                        j = p;
                    } else {
                        p = expect('RBRACK', p);
                        node = {
                            type: 'slice', obj: node,
                            from: hasStart ? startExpr : null, to: endExpr, step: null,
                            start: node.start, end: tok(p - 1).end
                        };
                        j = p;
                    }
                } else {
                    p = expect('RBRACK', p);
                    node = { type: 'index', obj: node, index: startExpr!, start: node.start, end: tok(p - 1).end };
                    j = p;
                }
            } else if (k === 'DOT') {
                if (kind(j + 1) !== 'ID') {
                    fail("Expected identifier after '.'", j + 1);
                }
                const a = tok(j + 1);
                node = {
                    type: 'dot', obj: node,
                    attr: { name: a.text, start: a.start, end: a.end },
                    start: node.start, end: a.end
                };
                j += 2;
            } else {
                return [node, j];
            }
        }
    }

    function parseForTarget(i: number, errMsg: string, hint?: string): R<ForTarget> {
        if (kind(i) === 'LBRACK') return parseDestrPattern(i);
        if (kind(i) !== 'ID') fail(errMsg, i, hint);
        return [name(i), i + 1];
    }

    function parseDictCompTail(keyExpr: Expr, valExpr: Expr, forIdx: number, openStart: number): R<DictCompExpr> {
        let j = skipNewlines(forIdx + 1);
        const [var1, t1End] = parseForTarget(j, "Expected identifier after 'for'");
        let var2: ForTarget | null = null;
        j = skipNewlines(t1End);
        if (kind(j) === 'COMMA') {
            j = skipNewlines(j + 1);
            const [v2, t2End] = parseForTarget(j, "Expected identifier after ','");
            var2 = v2;
            j = skipNewlines(t2End);
        }
        j = expect('IN', j);
        j = skipNewlines(j);
        const [iterExpr, iterEnd] = parseExpr(j);
        j = skipNewlines(iterEnd);
        let cond: Expr | null = null;
        if (kind(j) === 'IF') {
            j = skipNewlines(j + 1);
            const [condExpr, condEnd] = parseExpr(j);
            cond = condExpr;
            j = skipNewlines(condEnd);
        }
        j = expect('RBRACE', j);
        return [{
            type: 'dict_comp',
            key: keyExpr,
            value: valExpr,
            name: var1,
            name2: var2,
            iter: iterExpr,
            cond,
            start: openStart,
            end: tok(j - 1).end
        }, j];
    }

    function parsePrimary(i: number): R<Expr> {
        const k = kind(i);
        const t = tok(i);
        switch (k) {
            case 'NUM':
                return [{ type: 'num', float: false, text: t.text, value: t.value as bigint, start: t.start, end: t.end }, i + 1];
            case 'FNUM':
                return [{ type: 'num', float: true, text: t.text, start: t.start, end: t.end }, i + 1];
            case 'STR':
                return [{ type: 'str', value: t.value as string, start: t.start, end: t.end }, i + 1];
            case 'FSTR': {
                const parts: Expr[] = [];
                for (const part of t.fparts ?? []) {
                    if (part.kind === 'lit') {
                        parts.push({ type: 'str', value: part.value, start: part.start, end: part.end });
                    } else if (!/^[ \t\r\n]*$/.test(part.text)) {
                        const subLex = tokenize(part.text, { offset: part.start, startLine: part.line, stripHeader: false });
                        if (subLex.errors.length > 0) {
                            errors.push(subLex.errors[0]);
                        } else {
                            let si = 0;
                            while (si < subLex.tokens.length && subLex.tokens[si].kind === 'NL') si++;
                            if (si >= subLex.tokens.length || subLex.tokens[si].kind === 'EOF') {
                                errors.push({
                                    message: 'Empty expression in f-string',
                                    hint: 'Put an expression inside `{...}`, or write `{{}}` for literal braces.',
                                    start: part.start,
                                    end: part.end,
                                    line: part.line
                                });
                            } else {
                                const sub = runParser(subLex.tokens, 'expr');
                                for (const err of sub.errors) errors.push(err);
                                if (sub.expr) parts.push(sub.expr);
                            }
                        }
                    }
                }
                return [{ type: 'fstr', parts, start: t.start, end: t.end }, i + 1];
            }
            case 'TRUE':
            case 'FALSE':
                return [{ type: 'bool', value: k === 'TRUE', start: t.start, end: t.end }, i + 1];
            case 'NONE':
                return [{ type: 'none', start: t.start, end: t.end }, i + 1];
            case 'FUNC': {
                const { params, result, headEnd, next } = parseParams(i + 1);
                const [body, e] = within(0, false, () => parseBlock(next));
                const fn: AnonFuncExpr = { type: 'anon_func', params, result, body, headEnd, start: t.start, end: body.end, line: t.line };
                return [fn, e];
            }
            case 'ID':
                return [{ type: 'id', name: t.text, start: t.start, end: t.end }, i + 1];
            case 'SELF':
                return [{ type: 'self', start: t.start, end: t.end, line: t.line }, i + 1];
            case 'SUPER': {
                let sj = i + 1;
                if (kind(sj) !== 'DOT') fail("Expected '.' after 'super'", sj, 'Write `super.method(args...)`.');
                sj++;
                if (kind(sj) !== 'ID') fail("Expected method name after 'super.'", sj);
                const method = name(sj);
                sj++;
                if (kind(sj) !== 'LPAREN') fail("Expected '(' after 'super." + method.name + "'", sj);
                const lparen = tok(sj).start;
                sj = skipNewlines(sj + 1);
                const args: Expr[] = [];
                if (kind(sj) !== 'RPAREN') {
                    let sa = parseExpr(sj);
                    args.push(sa[0]);
                    sj = skipNewlines(sa[1]);
                    while (kind(sj) === 'COMMA') {
                        sj = skipNewlines(sj + 1);
                        if (kind(sj) === 'RPAREN') break;
                        sa = parseExpr(sj);
                        args.push(sa[0]);
                        sj = skipNewlines(sa[1]);
                    }
                }
                sj = expect('RPAREN', sj);
                const rparen = tok(sj - 1).end;
                return [{
                    type: 'super_call', method, args, lparen, rparen,
                    line: t.line, start: t.start, end: rparen
                }, sj];
            }
            case 'LPAREN': {
                const [inner, j] = parseExpr(i + 1);
                return [inner, expect('RPAREN', j)];
            }
            case 'LBRACK': {
                let j = skipNewlines(i + 1);
                if (kind(j) === 'RBRACK') {
                    return [{ type: 'list', elems: [], start: t.start, end: tok(j).end }, j + 1];
                }
                const elems: Expr[] = [];
                if (kind(j) === 'STAR') {
                    const starTok = tok(j);
                    const [spExpr, spEnd] = parseExpr(j + 1);
                    elems.push({ type: 'spread', expr: spExpr, start: starTok.start, end: spExpr.end });
                    j = skipNewlines(spEnd);
                } else {
                    const first = parseExpr(j);
                    j = skipNewlines(first[1]);
                    if (kind(j) === 'FOR') {
                        j = skipNewlines(j + 1);
                        const [var1, t1End] = parseForTarget(j, "Expected identifier after 'for'");
                        let var2: ForTarget | null = null;
                        j = skipNewlines(t1End);
                        if (kind(j) === 'COMMA') {
                            j = skipNewlines(j + 1);
                            const [v2, t2End] = parseForTarget(j, "Expected identifier after ','");
                            var2 = v2;
                            j = skipNewlines(t2End);
                        }
                        j = expect('IN', j);
                        j = skipNewlines(j);
                        const iterR = parseExpr(j);
                        j = skipNewlines(iterR[1]);
                        let cond: Expr | null = null;
                        if (kind(j) === 'IF') {
                            j = skipNewlines(j + 1);
                            const condR = parseExpr(j);
                            cond = condR[0];
                            j = skipNewlines(condR[1]);
                        }
                        j = expect('RBRACK', j);
                        return [{
                            type: 'list_comp',
                            elem: first[0],
                            name: var1,
                            name2: var2,
                            iter: iterR[0],
                            cond,
                            start: t.start,
                            end: tok(j - 1).end
                        }, j];
                    }
                    elems.push(first[0]);
                }
                if (kind(j) === 'COMMA') {
                    j = skipNewlines(j + 1);
                    while (kind(j) !== 'RBRACK') {
                        if (kind(j) === 'STAR') {
                            const starTok = tok(j);
                            const [spExpr, spEnd] = parseExpr(j + 1);
                            elems.push({ type: 'spread', expr: spExpr, start: starTok.start, end: spExpr.end });
                            j = skipNewlines(spEnd);
                        } else {
                            const r = parseExpr(j);
                            elems.push(r[0]);
                            j = skipNewlines(r[1]);
                        }
                        if (kind(j) === 'COMMA') {
                            j = skipNewlines(j + 1);
                        } else if (kind(j) !== 'RBRACK') {
                            expect('RBRACK', j);
                        }
                    }
                } else if (kind(j) !== 'RBRACK') {
                    expect('RBRACK', j);
                }
                return [{ type: 'list', elems, start: t.start, end: tok(j).end }, j + 1];
            }
            case 'LBRACE': {
                let j = skipNewlines(i + 1);
                if (kind(j) === 'RBRACE') {
                    return [{ type: 'dict', pairs: [], start: t.start, end: tok(j).end }, j + 1];
                }
                const pairs: DictEntry[] = [];
                if (kind(j) === 'STARSTAR') {
                    const ssTok = tok(j);
                    const [spExpr, spEnd] = parseExpr(skipNewlines(j + 1));
                    pairs.push({ spread: true, expr: spExpr, start: ssTok.start, end: spExpr.end });
                    j = skipNewlines(spEnd);
                } else {
                    const kt = tok(j);
                    const afterK = skipNewlines(j + 1);
                    const isSimpleKey = (kt.kind === 'STR' || kt.kind === 'ID') && kind(afterK) === 'COLON';
                    if (isSimpleKey) {
                        const vr = parseExpr(skipNewlines(afterK + 1));
                        j = skipNewlines(vr[1]);
                        if (kind(j) === 'FOR') {
                            const kNode: Expr = kt.kind === 'ID'
                                ? { type: 'id', name: kt.text, start: kt.start, end: kt.end }
                                : { type: 'str', value: kt.value as string, start: kt.start, end: kt.end };
                            return parseDictCompTail(kNode, vr[0], j, t.start);
                        }
                        const key: Name = kt.kind === 'STR'
                            ? { name: kt.value as string, start: kt.start, end: kt.end }
                            : { name: kt.text, start: kt.start, end: kt.end };
                        pairs.push({ key, quoted: kt.kind === 'STR', value: vr[0] });
                    } else {
                        const kr = parseExpr(j);
                        const cj = skipNewlines(kr[1]);
                        if (kind(cj) !== 'COLON') {
                            fail('Invalid dict key', j, 'A dict key is a name or a string: `{name: 1, "two words": 2}`.');
                        }
                        const vr = parseExpr(skipNewlines(cj + 1));
                        const afterV = skipNewlines(vr[1]);
                        if (kind(afterV) !== 'FOR') {
                            fail('Invalid dict key', j, 'A dict key is a name or a string: `{name: 1, "two words": 2}`.');
                        }
                        return parseDictCompTail(kr[0], vr[0], afterV, t.start);
                    }
                }
                if (kind(j) === 'COMMA') {
                    j = skipNewlines(j + 1);
                    while (kind(j) !== 'RBRACE') {
                        if (kind(j) === 'STARSTAR') {
                            const ssTok = tok(j);
                            const [spExpr, spEnd] = parseExpr(skipNewlines(j + 1));
                            pairs.push({ spread: true, expr: spExpr, start: ssTok.start, end: spExpr.end });
                            j = skipNewlines(spEnd);
                        } else {
                            const kt = tok(j);
                            let key: Name;
                            let quoted = false;
                            if (kt.kind === 'STR') {
                                key = { name: kt.value as string, start: kt.start, end: kt.end };
                                quoted = true;
                            } else if (kt.kind === 'ID') {
                                key = { name: kt.text, start: kt.start, end: kt.end };
                            } else {
                                fail('Invalid dict key', j, 'A dict key is a name or a string: `{name: 1, "two words": 2}`.');
                            }
                            j = expect('COLON', j + 1);
                            j = skipNewlines(j);
                            const v = parseExpr(j);
                            pairs.push({ key, quoted, value: v[0] });
                            j = skipNewlines(v[1]);
                        }
                        if (kind(j) === 'COMMA') {
                            j = skipNewlines(j + 1);
                        } else if (kind(j) !== 'RBRACE') {
                            expect('RBRACE', j);
                        }
                    }
                } else if (kind(j) !== 'RBRACE') {
                    expect('RBRACE', j);
                }
                return [{ type: 'dict', pairs, start: t.start, end: tok(j).end }, j + 1];
            }
            default:
                return unexpected(i);
        }
    }

    // ---- Statements -----------------------------------------------------

    /** How many loops are around this statement, and whether it is deferred. A proc begins anew. */
    let loops = 0;
    let deferred = false;

    function within<T>(inLoops: number, isDeferred: boolean, read: () => T): T {
        const before = { loops, deferred };
        loops = inLoops;
        deferred = isDeferred;
        try {
            return read();
        } finally {
            ({ loops, deferred } = before);
        }
    }

    /** Say so when `break` or `continue` has no loop. Reading goes on behind it. */
    function inALoop(i: number): void {
        if (loops > 0) return;
        note(new ParseFail("'" + tok(i).text + (deferred ? "' cannot lead out of a 'defer'" : "' outside of loop"), i));
    }

    /** How many blocks are open: `defer` asks for that. */
    let blocks = 0;

    function parseBlock(i: number): R<Block> {
        const start = expect('LBRACE', i);
        blocks++;
        try {
            return parseOpenBlock(tok(i), start);
        } finally {
            blocks--;
        }
    }

    function parseOpenBlock(open: Token, from: number): R<Block> {
        let j = from;
        j = skipNewlines(j);
        const stmts: Stmt[] = [];
        for (;;) {
            const k = kind(j);
            if (k === 'RBRACE') {
                if (strayCloses > 0) {
                    strayCloses--;
                    j = skipNewlines(j + 1);
                    continue;
                }
                return [{ stmts, start: open.start, end: tok(j).end, closed: true }, j + 1];
            }
            if (k === 'EOF') {
                note(new ParseFail("Unexpected token '<eof>'", j, 'This `{` is never closed.'), open);
                return [{ stmts, start: open.start, end: tok(j).end, closed: false }, j];
            }
            j = statementInto(stmts, j);
        }
    }

    /** `defer` is this word only where another statement could begin behind it on the same line. */
    function isDefer(i: number): boolean {
        return kind(i) === 'ID' && tok(i).text === 'defer' && (DEFER_START.has(kind(i + 1)) || DEFER_NOT.has(kind(i + 1)));
    }

    /** Parse one statement into `out`; on an error, note it and resync. */
    function statementInto(out: Stmt[], i: number): number {
        try {
            const [stmt, j] = parseStmt(i);
            out.push(stmt);
            return skipNewlines(j);
        } catch (e) {
            if (!(e instanceof ParseFail)) throw e;
            note(e);
            return skipNewlines(resync(i, e.index));
        }
    }

    function note(e: ParseFail, at?: Token): void {
        let t = at ?? tok(e.index);
        let start = t.start;
        let end = t.end;
        if (!at && (t.kind === 'NL' || t.kind === 'EOF') && e.index > 0) {
            // Nothing to underline at a line end: point at what came before.
            const p = tok(e.index - 1);
            if (p.kind !== 'NL') {
                start = p.start;
                end = p.end;
            }
        }
        errors.push({ message: e.message, hint: e.hint, start, end, line: tok(e.index).line });
    }

    function resync(stmtStart: number, errIndex: number): number {
        let j = Math.max(errIndex, stmtStart);
        if (j === stmtStart && kind(j) !== 'EOF') {
            if (kind(j) === 'LBRACE') strayCloses++;
            j++;
        }
        let depth = 0;
        for (;;) {
            const k = kind(j);
            if (k === 'EOF') break;
            if (kind(j - 1) === 'NL') break;
            if (k === 'LBRACE') {
                depth++;
            } else if (k === 'RBRACE') {
                if (depth === 0) break;
                depth--;
            }
            j++;
        }
        if (depth > 0) strayCloses += depth;
        return j;
    }

    function parseLvalue(i: number): R<Expr> {
        const t = tok(i);
        let node: Expr;
        if (kind(i) === 'ID') {
            node = { type: 'id', name: t.text, start: t.start, end: t.end };
        } else if (kind(i) === 'SELF') {
            node = { type: 'self', start: t.start, end: t.end, line: t.line };
        } else {
            fail('Expected identifier', i);
        }
        let j = i + 1;
        for (;;) {
            const k = kind(j);
            if (k === 'DOT') {
                if (kind(j + 1) !== 'ID') fail("Expected identifier after '.'", j + 1);
                const a = tok(j + 1);
                node = {
                    type: 'dot', obj: node,
                    attr: { name: a.text, start: a.start, end: a.end },
                    start: node.start, end: a.end
                };
                j += 2;
            } else if (k === 'LBRACK') {
                const r = parseExpr(j + 1);
                const e = expect('RBRACK', r[1]);
                node = { type: 'index', obj: node, index: r[0], start: node.start, end: tok(e - 1).end };
                j = e;
            } else {
                return [node, j];
            }
        }
    }

    function name(i: number): Name {
        const t = tok(i);
        return { name: t.text, start: t.start, end: t.end };
    }

    function parseDestrPattern(i: number): R<DestrPattern> {
        const open = tok(i);
        let j = expect('LBRACK', i);
        j = skipNewlines(j);
        const items: DestrPatternItem[] = [];
        while (kind(j) !== 'RBRACK') {
            const tk = kind(j);
            if (tk === 'LBRACK') {
                const [sub, next] = parseDestrPattern(j);
                items.push(sub);
                j = skipNewlines(next);
            } else if (tk === 'ID') {
                items.push({ type: 'id', name: name(j) });
                j = skipNewlines(j + 1);
            } else {
                fail("Expected identifier or '[' in destructuring pattern", j, 'Write a variable name, `_`, or a nested `[...]` pattern.');
            }
            if (kind(j) === 'COMMA') {
                j = skipNewlines(j + 1);
            } else if (kind(j) !== 'RBRACK') {
                expect('RBRACK', j);
            }
        }
        return [{ type: 'pattern', items, start: open.start, end: tok(j).end }, j + 1];
    }

    function isDestrAssignAhead(i: number): boolean {
        let depth = 0;
        let j = i;
        while (j < toks.length) {
            const tk = toks[j].kind;
            if (tk === 'LBRACK') {
                depth++;
            } else if (tk === 'RBRACK') {
                depth--;
                if (depth === 0) {
                    return j + 1 < toks.length && toks[j + 1].kind === 'ASSIGN';
                }
            } else if (tk === 'EOF') {
                return false;
            }
            j++;
        }
        return false;
    }

    function parseClass(i: number): R<ClassStmt> {
        const first = tok(i);
        let j = i + 1;
        if (kind(j) !== 'ID') fail("Expected class name after 'class'", j);
        const clsName = name(j);
        j++;
        let parent: Expr | null = null;
        if (kind(j) === 'EXTENDS') {
            const [pe, next] = parsePostfix(j + 1);
            parent = pe;
            j = next;
        }
        j = expect('LBRACE', skipNewlines(j));
        j = skipNewlines(j);
        const instFields: ClassField[] = [];
        const staticFields: ClassField[] = [];
        const instMethods: ClassMethod[] = [];
        const staticMethods: ClassMethod[] = [];
        const members: (ClassField | ClassMethod)[] = [];
        const instFieldSet = new Set<string>();
        const instMethodSet = new Set<string>();
        const staticFieldSet = new Set<string>();
        const staticMethodSet = new Set<string>();
        while (kind(j) !== 'RBRACE') {
            if (kind(j) === 'EOF') expect('RBRACE', j);
            const mk = kind(j);
            const mTok = tok(j);
            if (mk === 'STATIC') {
                j++;
                const nk = kind(j);
                if (nk === 'ALLOC') {
                    let fj = j + 1;
                    if (kind(fj) !== 'ID') fail("Expected field name after 'static alloc'", fj);
                    const sfName = name(fj);
                    if (staticFieldSet.has(sfName.name)) {
                        fail("Duplicate static field '" + sfName.name + "' in class '" + clsName.name + "'", fj);
                    }
                    if (staticMethodSet.has(sfName.name)) {
                        fail("Duplicate static member '" + sfName.name + "' in class '" + clsName.name + "'", fj);
                    }
                    staticFieldSet.add(sfName.name);
                    noFieldType(fj + 1);
                    fj = expect('ASSIGN', fj + 1);
                    const [init, next] = parseExpr(fj);
                    const fld: ClassField = {
                        type: 'field', name: sfName, init, isStatic: true,
                        line: mTok.line, start: mTok.start, end: init.end
                    };
                    staticFields.push(fld);
                    members.push(fld);
                    j = skipNewlines(next);
                } else if (nk === 'FUNC') {
                    const mj = j + 1;
                    if (kind(mj) !== 'ID') fail("Expected method name after 'static proc'", mj);
                    const smName = name(mj);
                    if (staticMethodSet.has(smName.name)) {
                        fail("Duplicate static method '" + smName.name + "' in class '" + clsName.name + "'", mj);
                    }
                    if (staticFieldSet.has(smName.name)) {
                        fail("Duplicate static member '" + smName.name + "' in class '" + clsName.name + "'", mj);
                    }
                    staticMethodSet.add(smName.name);
                    const { params, result, headEnd, next } = parseParams(mj + 1);
                    const [body, bEnd] = within(0, false, () => parseBlock(next));
                    const meth: ClassMethod = {
                        type: 'method', name: smName, params, result, body, headEnd, isStatic: true,
                        line: mTok.line, start: mTok.start, end: body.end
                    };
                    staticMethods.push(meth);
                    members.push(meth);
                    j = skipNewlines(bEnd);
                } else {
                    fail("Expected 'alloc' or 'proc' after 'static' in class body", j);
                }
            } else if (mk === 'ALLOC') {
                let fj = j + 1;
                if (kind(fj) !== 'ID') fail("Expected field name after 'alloc'", fj);
                const fName = name(fj);
                if (instFieldSet.has(fName.name)) {
                    fail("Duplicate field '" + fName.name + "' in class '" + clsName.name + "'", fj);
                }
                if (instMethodSet.has(fName.name)) {
                    fail("Duplicate member '" + fName.name + "' in class '" + clsName.name + "'", fj);
                }
                instFieldSet.add(fName.name);
                noFieldType(fj + 1);
                fj = expect('ASSIGN', fj + 1);
                const [init, next] = parseExpr(fj);
                const fld: ClassField = {
                    type: 'field', name: fName, init, isStatic: false,
                    line: mTok.line, start: mTok.start, end: init.end
                };
                instFields.push(fld);
                members.push(fld);
                j = skipNewlines(next);
            } else if (mk === 'FUNC') {
                const mj = j + 1;
                if (kind(mj) !== 'ID') fail("Expected method name after 'proc'", mj);
                const mName = name(mj);
                if (instMethodSet.has(mName.name)) {
                    fail("Duplicate method '" + mName.name + "' in class '" + clsName.name + "'", mj);
                }
                if (instFieldSet.has(mName.name)) {
                    fail("Duplicate member '" + mName.name + "' in class '" + clsName.name + "'", mj);
                }
                instMethodSet.add(mName.name);
                const { params, result, headEnd, next } = parseParams(mj + 1);
                const [body, bEnd] = within(0, false, () => parseBlock(next));
                const meth: ClassMethod = {
                    type: 'method', name: mName, params, result, body, headEnd, isStatic: false,
                    line: mTok.line, start: mTok.start, end: body.end
                };
                instMethods.push(meth);
                members.push(meth);
                j = skipNewlines(bEnd);
            } else {
                fail("Only 'alloc', 'proc', and 'static' declarations are allowed in a class body", j);
            }
        }
        return [{
            type: 'class',
            name: clsName,
            parent,
            instFields,
            staticFields,
            instMethods,
            staticMethods,
            members,
            closed: true,
            start: first.start,
            end: tok(j).end,
            line: first.line
        }, j + 1];
    }

    function parseStmt(i: number): R<Stmt> {
        const k = kind(i);
        const first = tok(i);
        const line = first.line;
        const start = first.start;
        switch (k) {
            case 'CLASS':
                return parseClass(i);
            case 'ALLOC': {
                if (kind(i + 1) === 'LBRACK') {
                    const [pattern, pEnd] = parseDestrPattern(i + 1);
                    const j = expect('ASSIGN', pEnd);
                    const [init, e] = parseExpr(j);
                    return [{ type: 'destr_decl', pattern, init, start, end: init.end, line }, e];
                }
                if (kind(i + 1) !== 'ID') {
                    fail("Expected identifier after 'alloc'", i + 1, 'Write `alloc name := value`.');
                }
                const nm = name(i + 1);
                let j = i + 2;
                if (kind(j) === 'COLON') [nm.typ, j] = parseType(j + 1);
                j = expect('ASSIGN', j);
                const [init, e] = parseExpr(j);
                return [{ type: 'decl', name: nm, init, start, end: init.end, line }, e];
            }
            case 'EMIT': {
                const [expr, e] = parseExpr(i + 1);
                return [{ type: 'emit', expr, start, end: expr.end, line }, e];
            }
            case 'FACTS': {
                const [expr, e] = parseExpr(i + 1);
                return [{ type: 'facts', expr, start, end: expr.end, line }, e];
            }
            case 'IMPORT': {
                if (kind(i + 1) !== 'STR') {
                    fail("Expected string literal after 'import'", i + 1, 'Imports are written `import "file.omg" as name`.');
                }
                const p = tok(i + 1);
                const j = expect('AS', i + 2);
                if (kind(j) !== 'ID') fail("Expected identifier after 'as'", j);
                const alias = name(j);
                return [{
                    type: 'import', path: p.value as string,
                    pathSpan: { start: p.start, end: p.end },
                    alias, start, end: alias.end, line
                }, j + 1];
            }
            case 'IF':
                return parseIf(i, false);
            case 'LOOP': {
                const [cond, j] = parseExpr(i + 1);
                const [body, e] = within(loops + 1, deferred, () => parseBlock(j));
                return [{ type: 'loop', cond, body, start, end: body.end, line }, e];
            }
            case 'FOR': {
                const [t1, t1End] = parseForTarget(i + 1, "Expected identifier after 'for'", 'Write `for item in sequence { ... }`.');
                let j = t1End;
                let t2: ForTarget | null = null;
                if (kind(j) === 'COMMA') {
                    const [v2, t2End] = parseForTarget(j + 1, "Expected identifier after ','");
                    t2 = v2;
                    j = t2End;
                }
                j = expect('IN', j);
                const [iter, b] = parseExpr(j);
                const [body, e] = within(loops + 1, deferred, () => parseBlock(b));
                return [{ type: 'for', name: t1, name2: t2, iter, body, start, end: body.end, line }, e];
            }
            case 'BREAK':
                inALoop(i);
                return [{ type: 'break', start, end: first.end, line }, i + 1];
            case 'CONTINUE':
                inALoop(i);
                return [{ type: 'continue', start, end: first.end, line }, i + 1];
            case 'FUNC': {
                if (kind(i + 1) !== 'ID') {
                    fail(
                        "Expected function name after 'proc'", i + 1,
                        kind(i + 1) === 'LPAREN' ? 'An anonymous proc is an expression: assign it with `alloc f := proc(...) { ... }` or pass it to a call.' : undefined
                    );
                }
                const nm = name(i + 1);
                const { params, result, headEnd, next } = parseParams(i + 2);
                const [body, e] = within(0, false, () => parseBlock(next));
                const fn: FuncStmt = { type: 'func', name: nm, params, result, body, headEnd, start, end: body.end, line };
                return [fn, e];
            }
            case 'RETURN': {
                if (deferred) note(new ParseFail("'return' cannot lead out of a 'defer'", i));
                const nk = kind(i + 1);
                if (nk === 'NL' || nk === 'RBRACE' || nk === 'EOF' || tok(i + 1).line > line) {
                    const expr: Expr = { type: 'none', start: first.start, end: first.end };
                    return [{ type: 'return', expr, implicit: true, start, end: first.end, line }, i + 1];
                }
                const [expr, e] = parseExpr(i + 1);
                return [{ type: 'return', expr, start, end: expr.end, line }, e];
            }
            case 'MATCH': {
                const [subject, sEnd] = parseExpr(i + 1);
                let j = expect('LBRACE', skipNewlines(sEnd));
                j = skipNewlines(j);
                const arms: MatchArm[] = [];
                let otherwise: Block | null = null;
                while (kind(j) === 'CASE') {
                    const caseTok = tok(j);
                    j = skipNewlines(j + 1);
                    const patterns: Expr[] = [];
                    let p = parseExpr(j);
                    patterns.push(p[0]);
                    j = skipNewlines(p[1]);
                    while (kind(j) === 'COMMA') {
                        j = skipNewlines(j + 1);
                        if (kind(j) === 'LBRACE') break;
                        p = parseExpr(j);
                        patterns.push(p[0]);
                        j = skipNewlines(p[1]);
                    }
                    const [body, bEnd] = parseBlock(j);
                    arms.push({ patterns, body, start: caseTok.start, end: body.end, line: caseTok.line });
                    j = skipNewlines(bEnd);
                }
                if (kind(j) === 'ELSE') {
                    const [eb, ebEnd] = parseBlock(skipNewlines(j + 1));
                    otherwise = eb;
                    j = skipNewlines(ebEnd);
                }
                if (kind(j) !== 'RBRACE') {
                    if (otherwise !== null) {
                        expect('RBRACE', j);
                    }
                    fail("Expected 'case', 'else', or '}' in match statement", j);
                }
                return [{ type: 'match', subject, arms, otherwise, closed: true, start, end: tok(j).end, line }, j + 1];
            }
            case 'LBRACK': {
                if (isDestrAssignAhead(i)) {
                    const [pattern, pEnd] = parseDestrPattern(i);
                    const j = expect('ASSIGN', pEnd);
                    const [value, e] = parseExpr(j);
                    return [{ type: 'destr_assign', pattern, value, start, end: value.end, line }, e];
                }
                const [expr, e] = parsePipeTail(parsePostfix(i));
                return [{ type: 'expr', expr, start, end: expr.end, line }, e];
            }
            case 'TRY': {
                const [body, b] = parseBlock(i + 1);
                let end = body.end;
                let j = skipNewlines(b);
                const handlers: ExceptClause[] = [];
                let finallyBody: Block | null = null;
                if (kind(j) === 'EXCEPT') {
                    while (kind(j) === 'EXCEPT') {
                        const last = handlers[handlers.length - 1];
                        if (last && last.kinds.length === 0) {
                            fail("Nothing is left for this 'except': the one before it takes every error", j,
                                'An `except` without a kind comes last.');
                        }
                        j++;
                        let excName: Name | null = null;
                        const kinds: Name[] = [];
                        if (kind(j) === 'ID') {
                            excName = name(j);
                            if (kind(j + 1) !== 'COLON' && ERROR_KINDS.has(excName.name)) {
                                const own = excName.name;
                                fail("'except " + own + "' takes every error and calls it '" + own + "'. For this kind alone write 'except err: " + own + "'", j);
                            }
                            j++;
                            while (kind(j) === (kinds.length === 0 ? 'COLON' : 'PIPE')) {
                                j = skipNewlines(j + 1);
                                if (kind(j) !== 'ID') {
                                    fail('Expected the name of a kind of error', j, 'Such as `except err: KeyError | IndexError { ... }`.');
                                }
                                const one = name(j);
                                while (kind(j + 1) === 'DOT') {
                                    if (kind(j + 2) !== 'ID') {
                                        fail('Expected the name of a kind of error', j + 2, 'Such as `except err: FileError.NotFound { ... }`.');
                                    }
                                    one.name += '.' + name(j + 2).name;
                                    one.end = name(j + 2).end;
                                    j += 2;
                                }
                                kinds.push(one);
                                j++;
                            }
                        }
                        const [eb, eEnd] = parseBlock(j);
                        handlers.push({ name: excName, kinds, body: eb });
                        end = eb.end;
                        j = kind(skipNewlines(eEnd)) === 'EXCEPT' ? skipNewlines(eEnd) : eEnd;
                    }
                    const jAfter = skipNewlines(j);
                    if (kind(jAfter) === 'FINALLY') {
                        const [fb, fEnd] = parseBlock(jAfter + 1);
                        finallyBody = fb;
                        end = fb.end;
                        j = fEnd;
                    }
                } else if (kind(j) === 'FINALLY') {
                    const [fb, fEnd] = parseBlock(j + 1);
                    finallyBody = fb;
                    end = fb.end;
                    j = fEnd;
                } else {
                    fail("Expected 'except' or 'finally' after 'try' block", j, 'Add an `except` or `finally` block after `try { ... }`.');
                }
                return [{ type: 'try', body, handlers, finallyBody, start, end, line }, j];
            }
            case 'SELF': {
                const sNext = kind(i + 1);
                if (sNext === 'ASSIGN' || AUG_OPS[sNext]) {
                    fail("Cannot reassign 'self'", i, '`self` is bound to the current instance and cannot be reassigned.');
                }
                const [target, j] = parseLvalue(i);
                const k2 = kind(j);
                const aug2 = AUG_OPS[k2];
                if (k2 === 'ASSIGN' || aug2) {
                    const [value, e] = parseExpr(j + 1);
                    if (target.type === 'dot') {
                        return [{ type: 'attr_assign', obj: target.obj, attr: target.attr, value, augOp: aug2, start, end: value.end, line }, e];
                    }
                    if (target.type === 'index') {
                        return [{ type: 'index_assign', obj: target.obj, index: target.index, value, augOp: aug2, start, end: value.end, line }, e];
                    }
                    fail("Cannot reassign 'self'", i);
                }
                const [expr, e] = parsePipeTail(parsePostfix(i));
                return [{ type: 'expr', expr, start, end: expr.end, line }, e];
            }
            case 'SUPER': {
                const [expr, e] = parsePipeTail(parsePostfix(i));
                return [{ type: 'expr', expr, start, end: expr.end, line }, e];
            }
            case 'ID': {
                const nextK = kind(i + 1);
                if (isDefer(i)) {
                    // A `try` whose `finally` is the deferred part. What follows it in its block
                    // stays beside it, where names are looked for as if it were in the `try`.
                    if (DEFER_NOT.has(nextK) || isDefer(i + 1)) {
                        fail("'" + (nextK === 'ID' ? 'defer' : tok(i + 1).text) + "' cannot be deferred", i + 1);
                    }
                    let last: Block;
                    let j: number;
                    if (nextK === 'LBRACE') {
                        [last, j] = within(0, true, () => parseBlock(i + 1));
                    } else {
                        const [one, e] = within(0, true, () => parseStmt(i + 1));
                        last = { stmts: [one], start: one.start, end: one.end, closed: true };
                        j = e;
                    }
                    const next = skipNewlines(j);
                    if (kind(next) === (blocks > 0 ? 'RBRACE' : 'EOF')) {
                        fail("Nothing follows this 'defer' in its block, so it would run at once", i);
                    }
                    const body: Block = { stmts: [], start: last.start, end: last.start, closed: true };
                    return [{ type: 'try', body, handlers: [], finallyBody: last, deferred: true, start, end: last.end, line }, j];
                }
                if (nextK === 'ASSIGN') {
                    const [value, e] = parseExpr(i + 2);
                    return [{ type: 'assign', name: name(i), value, start, end: value.end, line }, e];
                }
                const aug1 = AUG_OPS[nextK];
                if (aug1) {
                    const [value, e] = parseExpr(i + 2);
                    return [{ type: 'assign', name: name(i), value, augOp: aug1, start, end: value.end, line }, e];
                }
                const [target, j] = parseLvalue(i);
                const k2 = kind(j);
                const aug2 = AUG_OPS[k2];
                if (k2 === 'ASSIGN' || aug2) {
                    const [value, e] = parseExpr(j + 1);
                    if (target.type === 'dot') {
                        return [{ type: 'attr_assign', obj: target.obj, attr: target.attr, value, augOp: aug2, start, end: value.end, line }, e];
                    }
                    if (target.type === 'index') {
                        return [{ type: 'index_assign', obj: target.obj, index: target.index, value, augOp: aug2, start, end: value.end, line }, e];
                    }
                    return [{ type: 'expr', expr: target, start, end: target.end, line }, j];
                }
                const [expr, e] = parsePipeTail(parsePostfix(i));
                return [{ type: 'expr', expr, start, end: expr.end, line }, e];
            }
            default:
                return unexpected(i);
        }
    }

    function parseIf(i: number, isElif: boolean): R<IfStmt> {
        const first = tok(i);
        const [cond, c] = parseExpr(i + 1);
        const [then, t] = parseBlock(c);
        const node: IfStmt = {
            type: 'if', cond, then, otherwise: null, isElif,
            start: first.start, end: then.end, line: first.line
        };
        let j = t;
        const jNext = skipNewlines(j);
        if (kind(jNext) === 'ELIF') {
            const [rest, e] = parseIf(jNext, true);
            node.otherwise = rest;
            node.end = rest.end;
            j = e;
        } else if (kind(jNext) === 'ELSE') {
            if (kind(jNext + 1) === 'IF') {
                const [rest, e] = parseIf(jNext + 1, true);
                node.otherwise = rest;
                node.end = rest.end;
                j = e;
            } else {
                const [blk, e] = parseBlock(jNext + 1);
                node.otherwise = blk;
                node.end = blk.end;
                j = e;
            }
        }
        return [node, j];
    }

    if (mode === 'expr') {
        const start = skipNewlines(0);
        try {
            const [expr, after] = parseExpr(start);
            const end = skipNewlines(after);
            if (kind(end) !== 'EOF') {
                unexpected(end);
            }
            return { stmts: [], expr, errors };
        } catch (e) {
            if (!(e instanceof ParseFail)) throw e;
            note(e);
            return { stmts: [], errors };
        }
    }

    const stmts: Stmt[] = [];
    let i = skipNewlines(0);
    while (kind(i) !== 'EOF') {
        if (kind(i) === 'RBRACE' && strayCloses > 0) {
            strayCloses--;
            i = skipNewlines(i + 1);
            continue;
        }
        i = statementInto(stmts, i);
    }
    return { stmts, errors };
}
