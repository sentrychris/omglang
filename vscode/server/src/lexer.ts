// The OMG lexer, ported from `tokenize` in src/compiler.omg.
//
// It makes the same tokens the compiler makes, and reports the same
// errors in the same words. The differences are the ones an editor
// needs: every token knows where it starts and ends, comments are kept,
// and an error does not stop the scan.

export type TokKind =
    | 'NUM' | 'FNUM' | 'STR' | 'FSTR' | 'ID'
    | 'TRUE' | 'FALSE' | 'NONE' | 'IF' | 'ELIF' | 'ELSE' | 'LOOP' | 'BREAK'
    | 'FOR' | 'IN' | 'CONTINUE' | 'NOT' | 'EMIT' | 'IMPORT' | 'AS'
    | 'FACTS' | 'FUNC' | 'RETURN' | 'AND' | 'OR' | 'ALLOC' | 'TRY' | 'EXCEPT' | 'FINALLY'
    | 'MATCH' | 'CASE'
    | 'CLASS' | 'EXTENDS' | 'SUPER' | 'SELF' | 'STATIC' | 'IS'
    | 'ASSIGN'
    | 'PLUS_ASSIGN' | 'MINUS_ASSIGN' | 'STAR_ASSIGN' | 'SLASH_ASSIGN' | 'DSLASH_ASSIGN'
    | 'PERCENT_ASSIGN' | 'AMP_ASSIGN' | 'PIPE_ASSIGN' | 'CARET_ASSIGN' | 'SHL_ASSIGN' | 'SHR_ASSIGN'
    | 'LBRACE' | 'RBRACE' | 'LPAREN' | 'RPAREN' | 'LBRACK' | 'RBRACK'
    | 'COMMA' | 'DOT' | 'DOTDOT' | 'DOTDOTEQ' | 'COLON' | 'QUESTION' | 'QQ' | 'PIPE_GT'
    | 'PLUS' | 'MINUS' | 'STAR' | 'STARSTAR' | 'PERCENT'
    | 'SLASH' | 'DSLASH' | 'SHL' | 'SHR' | 'AMP' | 'PIPE' | 'CARET' | 'TILDE'
    | 'GE' | 'LE' | 'EQ' | 'NE' | 'GT' | 'LT' | 'NL' | 'EOF';

export type FStrPart =
    | { kind: 'lit'; value: string; start: number; end: number }
    | { kind: 'expr'; text: string; start: number; end: number; line: number };

export interface Token {
    kind: TokKind;
    /** Source text of the token. */
    text: string;
    /** Decoded value of a string literal; the integer of a NUM. */
    value?: string | bigint;
    /** Structured segments of an `f"..."` interpolated string. */
    fparts?: FStrPart[];
    start: number;
    end: number;
    /** 1-based line, counted the way the compiler counts it. */
    line: number;
}

export interface Comment {
    start: number;
    end: number;
    block: boolean;
    /** 0-based line of the first and last character. */
    startLine: number;
    endLine: number;
}

export interface SyntaxIssue {
    /** The compiler's message, without the "on line N in file" tail. */
    message: string;
    /** A line of advice for the editor; the compiler does not print it. */
    hint?: string;
    start: number;
    end: number;
    /** The line the compiler would name. */
    line: number;
    severity?: 'error' | 'warning';
}

export interface LexResult {
    tokens: Token[];
    comments: Comment[];
    errors: SyntaxIssue[];
    warnings: SyntaxIssue[];
    /** Offset of the first character of each line. */
    lineStarts: number[];
    /** Range of the `;;;omg` header line, when there is one. */
    header?: { start: number; end: number };
}

const KEYWORD_KINDS: Record<string, TokKind> = {
    if: 'IF', elif: 'ELIF', else: 'ELSE', loop: 'LOOP', break: 'BREAK',
    for: 'FOR', in: 'IN', continue: 'CONTINUE', not: 'NOT', emit: 'EMIT',
    import: 'IMPORT', as: 'AS', facts: 'FACTS', proc: 'FUNC',
    return: 'RETURN', and: 'AND', or: 'OR', alloc: 'ALLOC', try: 'TRY',
    except: 'EXCEPT', finally: 'FINALLY', match: 'MATCH', case: 'CASE',
    class: 'CLASS', extends: 'EXTENDS', super: 'SUPER', self: 'SELF',
    static: 'STATIC', is: 'IS',
    true: 'TRUE', false: 'FALSE', none: 'NONE'
};

/** Every reserved word, in the order the compiler lists them. */
export const KEYWORD_LIST: readonly string[] = Object.keys(KEYWORD_KINDS);

export function isKeyword(word: string): boolean {
    return Object.prototype.hasOwnProperty.call(KEYWORD_KINDS, word);
}

const SINGLE: Record<string, TokKind> = {
    '{': 'LBRACE', '}': 'RBRACE', '(': 'LPAREN', ')': 'RPAREN',
    '[': 'LBRACK', ']': 'RBRACK', ',': 'COMMA', '.': 'DOT', ':': 'COLON', '?': 'QUESTION',
    '+': 'PLUS', '-': 'MINUS', '*': 'STAR', '/': 'SLASH', '%': 'PERCENT',
    '&': 'AMP', '|': 'PIPE', '^': 'CARET', '~': 'TILDE', '<': 'LT', '>': 'GT'
};

const TRIPLE: Record<string, TokKind> = {
    '//=': 'DSLASH_ASSIGN', '<<=': 'SHL_ASSIGN', '>>=': 'SHR_ASSIGN', '..=': 'DOTDOTEQ'
};

const DOUBLE: Record<string, TokKind> = {
    ':=': 'ASSIGN', '==': 'EQ', '!=': 'NE', '<=': 'LE', '>=': 'GE',
    '<<': 'SHL', '>>': 'SHR', '//': 'DSLASH', '..': 'DOTDOT',
    '**': 'STARSTAR', '|>': 'PIPE_GT', '??': 'QQ',
    '+=': 'PLUS_ASSIGN', '-=': 'MINUS_ASSIGN', '*=': 'STAR_ASSIGN',
    '/=': 'SLASH_ASSIGN', '%=': 'PERCENT_ASSIGN', '&=': 'AMP_ASSIGN',
    '|=': 'PIPE_ASSIGN', '^=': 'CARET_ASSIGN'
};

const I64_MAX = 9223372036854775807n;

function isDigit(c: number): boolean {
    return c >= 48 && c <= 57;
}

function isBinDigit(c: number): boolean {
    return c === 48 || c === 49;
}

function isOctDigit(c: number): boolean {
    return c >= 48 && c <= 55;
}

function isHexDigit(c: number): boolean {
    return (c >= 48 && c <= 57) || (c >= 97 && c <= 102) || (c >= 65 && c <= 70);
}

function hexVal(c: number): number {
    if (c >= 48 && c <= 57) return c - 48;
    if (c >= 97 && c <= 102) return c - 87;
    return c - 55;
}

function isAlpha(c: number): boolean {
    return (c >= 97 && c <= 122) || (c >= 65 && c <= 90) || c === 95;
}

function isAlnum(c: number): boolean {
    return isAlpha(c) || isDigit(c);
}

/** What a backslash escape stands for. Unknown ones keep the backslash. */
function decodeEscape(c: string): string {
    switch (c) {
        case 'n': return '\n';
        case 't': return '\t';
        case 'r': return '\r';
        case '\\': return '\\';
        case '"': return '"';
        case '0': return '\0';
        case "'": return "'";
        default: return '\\' + c;
    }
}

export const KNOWN_ESCAPES = 'ntr\\"0\'xu';

function unexpectedCharHint(src: string, i: number): string | undefined {
    const c = src[i];
    switch (c) {
        case '!':
            return 'OMG has no `!`. Write `not x`, or `!=` to compare.';
        case "'":
            return 'Strings use double quotes: "like this".';
        case ';':
            return 'Statements are not ended with `;`. Just start the next one.';
        case '=':
            return 'Use `:=` to assign and `==` to compare.';
        case '@':
        case '$':
        case '`':
        case '\\':
            return undefined;
        default:
            return undefined;
    }
}

export interface TokenizeOptions {
    offset?: number;
    startLine?: number;
    stripHeader?: boolean;
}

export function tokenize(src: string, opts?: TokenizeOptions): LexResult {
    const n = src.length;
    const baseOffset = opts?.offset ?? 0;
    const tokens: Token[] = [];
    const comments: Comment[] = [];
    const errors: SyntaxIssue[] = [];
    const warnings: SyntaxIssue[] = [];

    const lineStarts: number[] = [0];
    for (let k = 0; k < n; k++) {
        if (src.charCodeAt(k) === 10) lineStarts.push(k + 1);
    }

    let i = 0;
    let line = opts?.startLine ?? 1;
    let header: LexResult['header'];

    // The `;;;omg` header: optional, and only on the first non-blank line.
    if (opts?.stripHeader !== false) {
        let j = 0;
        let l = 1;
        while (j < n) {
            const c = src.charCodeAt(j);
            if (c === 10) { l++; j++; } else if (c === 32 || c === 9 || c === 13) { j++; } else { break; }
        }
        if (src.startsWith(';;;omg', j)) {
            const hs = j;
            j += 6;
            while (j < n && src.charCodeAt(j) !== 10) j++;
            header = { start: baseOffset + hs, end: baseOffset + j };
            if (j < n) { j++; l++; }
            i = j;
            line = l;
        }
    }

    const push = (kind: TokKind, start: number, end: number, value?: string | bigint): void => {
        tokens.push({ kind, text: src.slice(start, end), value, start: baseOffset + start, end: baseOffset + end, line });
    };

    /** Decode a backslash escape starting at `i` (where `src[i] === '\\'` and `i + 1 < n`). */
    function readStringEscape(): string {
        const esc = src.charCodeAt(i + 1);
        if (esc === 120) {
            if (i + 3 < n && isHexDigit(src.charCodeAt(i + 2)) && isHexDigit(src.charCodeAt(i + 3))) {
                const cp = (hexVal(src.charCodeAt(i + 2)) << 4) | hexVal(src.charCodeAt(i + 3));
                i += 4;
                return String.fromCodePoint(cp);
            }
            errors.push({
                message: 'Invalid \\x escape sequence',
                hint: 'Write two hex digits after `\\x`, as in `\\x41`.',
                start: baseOffset + i, end: baseOffset + Math.min(n, i + 2), line
            });
            i += 2;
            return '';
        }
        if (esc === 117) {
            if (i + 2 < n && src.charCodeAt(i + 2) === 123) {
                let k = i + 3;
                let cp = 0;
                let count = 0;
                while (k < n && isHexDigit(src.charCodeAt(k)) && count < 6) {
                    cp = cp * 16 + hexVal(src.charCodeAt(k));
                    k++;
                    count++;
                }
                if (count >= 1 && k < n && src.charCodeAt(k) === 125 && cp <= 0x10ffff && !(cp >= 0xd800 && cp <= 0xdfff)) {
                    i = k + 1;
                    return String.fromCodePoint(cp);
                }
                const errEnd = k < n && src.charCodeAt(k) === 125 ? k + 1 : k;
                const nextI = Math.max(i + 2, errEnd);
                errors.push({
                    message: 'Invalid \\u escape sequence',
                    hint: 'Write `\\uNNNN` (4 hex digits) or `\\u{H...}` (1 to 6 hex digits, valid Unicode scalar value).',
                    start: baseOffset + i, end: baseOffset + Math.min(n, nextI), line
                });
                i = nextI;
                return '';
            }
            if (
                i + 5 < n &&
                isHexDigit(src.charCodeAt(i + 2)) &&
                isHexDigit(src.charCodeAt(i + 3)) &&
                isHexDigit(src.charCodeAt(i + 4)) &&
                isHexDigit(src.charCodeAt(i + 5))
            ) {
                const cp =
                    (hexVal(src.charCodeAt(i + 2)) << 12) |
                    (hexVal(src.charCodeAt(i + 3)) << 8) |
                    (hexVal(src.charCodeAt(i + 4)) << 4) |
                    hexVal(src.charCodeAt(i + 5));
                if (cp >= 0xd800 && cp <= 0xdfff) {
                    errors.push({
                        message: 'Invalid \\u escape sequence',
                        hint: 'UTF-16 surrogates (`\\uD800`–`\\uDFFF`) are not valid Unicode scalar values.',
                        start: baseOffset + i, end: baseOffset + i + 6, line
                    });
                    i += 6;
                    return '';
                }
                i += 6;
                return String.fromCodePoint(cp);
            }
            errors.push({
                message: 'Invalid \\u escape sequence',
                hint: 'Write `\\uNNNN` (4 hex digits) or `\\u{H...}` (1 to 6 hex digits).',
                start: baseOffset + i, end: baseOffset + Math.min(n, i + 2), line
            });
            i += 2;
            return '';
        }
        const decoded = decodeEscape(src[i + 1]);
        i += 2;
        return decoded;
    }

    /** Skip a nested `"..."` or `f"..."` inside an f-string `{...}` expression. */
    function skipNestedString(isFStr: boolean): void {
        i += isFStr ? 2 : 1;
        while (i < n) {
            const ch = src.charCodeAt(i);
            if (ch === 34) {
                i++;
                return;
            }
            if (ch === 92 && i + 1 < n) {
                i += 2;
                continue;
            }
            if (isFStr && ch === 123) {
                if (i + 1 < n && src.charCodeAt(i + 1) === 123) {
                    i += 2;
                    continue;
                }
                i++;
                if (skipBalancedFExpr()) i++;
                continue;
            }
            if (isFStr && ch === 125 && i + 1 < n && src.charCodeAt(i + 1) === 125) {
                i += 2;
                continue;
            }
            if (ch === 10) line++;
            i++;
        }
    }

    /**
     * Advance `i` past the body of an f-string `{...}` expression (starting
     * right after `{`). Stops with `i` pointing at the matching `}` and
     * returns true, or at `n` and returns false if unterminated.
     */
    /** Where a `:` began the format of the value that skipBalancedFExpr went over, or -1. */
    let formatAt = -1;

    function skipBalancedFExpr(): boolean {
        let format = -1;
        let asked = 0;               // the `?` that still wait for their `:`
        let braceDepth = 0;
        let parenDepth = 0;
        let brackDepth = 0;
        while (i < n) {
            const ec = src.charCodeAt(i);
            if (ec === 10) {
                line++;
                i++;
            } else if (ec === 35) {
                while (i < n && src.charCodeAt(i) !== 10) i++;
            } else if (ec === 47 && i + 1 < n && src.charCodeAt(i + 1) === 42) {
                i += 2;
                while (i + 1 < n && (src.charCodeAt(i) !== 42 || src.charCodeAt(i + 1) !== 47)) {
                    if (src.charCodeAt(i) === 10) line++;
                    i++;
                }
                if (i + 1 < n) {
                    i += 2;
                } else {
                    if (i < n && src.charCodeAt(i) === 10) line++;
                    i = n;
                }
            } else if (ec === 102 && i + 1 < n && src.charCodeAt(i + 1) === 34 && (i === 0 || !isAlnum(src.charCodeAt(i - 1)))) {
                skipNestedString(true);
            } else if (ec === 34) {
                skipNestedString(false);
            } else if (ec === 123) {
                braceDepth++;
                i++;
            } else if (ec === 125) {
                if (braceDepth === 0 && parenDepth === 0 && brackDepth === 0) {
                    formatAt = format;
                    return true;
                }
                if (braceDepth > 0) braceDepth--;
                i++;
            } else if (ec === 40) {
                parenDepth++;
                i++;
            } else if (ec === 41) {
                if (parenDepth > 0) parenDepth--;
                i++;
            } else if (ec === 91) {
                brackDepth++;
                i++;
            } else if (ec === 93) {
                if (brackDepth > 0) brackDepth--;
                i++;
            } else if (ec === 63 && src.charCodeAt(i + 1) === 63) {
                i += 2;
            } else if ((ec === 63 || ec === 58) && braceDepth + parenDepth + brackDepth === 0) {
                if (ec === 63) asked++;
                else if (asked > 0) asked--;
                else if (format < 0) format = i;
                i++;
            } else {
                i++;
            }
        }
        return false;
    }

    /**
     * What stands behind the `:` of `{value:format}`, as `read_format` in
     * src/compiler.omg reads it. The expressions for its width and its
     * digits go into `parts`.
     */
    function readFormat(lo: number, hi: number, fromLine: number, parts: FStrPart[]): void {
        const wrong = (message: string, hint: string, at = lo, end = hi): void => {
            errors.push({ message, hint, start: baseOffset + at, end: baseOffset + Math.max(end, at + 1), line: fromLine });
        };
        const unknown = 'Unknown format in f-string';
        const grammar = 'A format is `[fill]<`, `>` or `^`, then `+`, `0`, the width, `,`, `.digits` and `x`, `X`, `b`, `o` or `f`, each only if it is wanted.';
        let at = lo;
        const count = (): 'number' | 'expr' | 'none' | 'bad' => {
            if (src[at] === '{' && at < hi) {
                const outer = i;
                const outerLine = line;
                i = at + 1;
                const closed = skipBalancedFExpr() && i < hi;
                const end = i;
                i = outer;
                line = outerLine;
                if (!closed || formatAt >= 0 || /^[ \t\r\n]*$/.test(src.slice(at + 1, end))) return 'bad';
                parts.push({ kind: 'expr', text: src.slice(at + 1, end), start: baseOffset + at + 1, end: baseOffset + end, line: fromLine });
                at = end + 1;
                return 'expr';
            }
            const from = at;
            while (at < hi && isDigit(src.charCodeAt(at))) at++;
            return at === from ? 'none' : at - from > 5 ? 'bad' : 'number';
        };
        const fill = /^(?:[\uD800-\uDBFF][\uDC00-\uDFFF]|[^])(?=[<>^])/.exec(src.slice(lo, hi));
        if (fill) at += fill[0].length;
        const side = at < hi && '<>^'.includes(src[at]);
        if (side) at++;
        if (at < hi && src[at] === '+') at++;
        const zero = at < hi && src[at] === '0';
        if (zero) at++;
        const width = count();
        const group = at < hi && src[at] === ',';
        if (group) at++;
        let digits: ReturnType<typeof count> = 'none';
        if (at < hi && src[at] === '.' && width !== 'bad') {
            at++;
            digits = count();
            if (digits === 'none') digits = 'bad';
        }
        const base = at < hi && 'xXbo'.includes(src[at]);
        if (base || (at < hi && src[at] === 'f')) at++;
        if (width === 'bad' || digits === 'bad' || at !== hi || lo === hi) {
            wrong(unknown, grammar);
        } else if ((zero && (side || group)) || (base && (group || digits !== 'none'))) {
            wrong('The parts of this format do not go together',
                '`0` puts zeros in front of a number up to its width, so it takes no side and no `,`. `x`, `X`, `b` and `o` take neither `,` nor digits.');
        }
    }

    while (i < n) {
        const c = src.charCodeAt(i);
        const d = i + 1 < n ? src.charCodeAt(i + 1) : -1;

        if (c === 32 || c === 9 || c === 13) {
            i++;
        } else if (c === 10) {
            push('NL', i, i + 1);
            line++;
            i++;
        } else if (c === 35) {
            const start = i;
            while (i < n && src.charCodeAt(i) !== 10) i++;
            comments.push({ start: baseOffset + start, end: baseOffset + i, block: false, startLine: line - 1, endLine: line - 1 });
        } else if (c === 47 && d === 42) {
            const start = i;
            const startLine = line;
            i += 2;
            while (i + 1 < n && (src.charCodeAt(i) !== 42 || src.charCodeAt(i + 1) !== 47)) {
                if (src.charCodeAt(i) === 10) line++;
                i++;
            }
            if (i + 1 < n) {
                i += 2;
            } else {
                if (i < n && src.charCodeAt(i) === 10) line++;
                i = n;
                errors.push({
                    message: 'Unterminated block comment starting',
                    hint: 'Close it with `*/`.',
                    start: baseOffset + start,
                    end: baseOffset + start + 2,
                    line: startLine
                });
            }
            comments.push({ start: baseOffset + start, end: baseOffset + i, block: true, startLine: startLine - 1, endLine: line - 1 });
        } else if (c === 48 && (d === 98 || d === 66)) {
            const start = i;
            i += 2;
            let clean = '';
            let sig = 0;
            let tooLarge = false;
            while (i < n) {
                const ch = src.charCodeAt(i);
                if (isBinDigit(ch)) {
                    if (sig > 0 || ch === 49) sig++;
                    if (sig > 63) tooLarge = true;
                    clean += src[i];
                    i++;
                } else if (ch === 95 && clean.length > 0 && i + 1 < n && isBinDigit(src.charCodeAt(i + 1))) {
                    i++;
                } else {
                    break;
                }
            }
            if (tooLarge) {
                errors.push({
                    message: 'Invalid binary literal',
                    hint: 'An integer holds 64 bits with a sign, so at most 63 binary digits.',
                    start: baseOffset + start, end: baseOffset + i, line
                });
                push('NUM', start, i, 0n);
            } else if (clean.length === 0) {
                errors.push({ message: 'Empty binary literal', hint: 'Write the bits after `0b`, as in `0b1010`.', start: baseOffset + start, end: baseOffset + i, line });
                push('NUM', start, i, 0n);
            } else {
                push('NUM', start, i, BigInt('0b' + clean));
            }
            noteGluedName(start);
        } else if (c === 48 && (d === 120 || d === 88)) {
            const start = i;
            i += 2;
            let clean = '';
            let sig = 0;
            let firstSig = 0;
            let tooLarge = false;
            while (i < n) {
                const ch = src.charCodeAt(i);
                if (isHexDigit(ch)) {
                    const v = hexVal(ch);
                    if (sig > 0 || v !== 0) {
                        if (sig === 0) firstSig = v;
                        sig++;
                    }
                    if (sig > 16 || (sig === 16 && firstSig >= 8)) tooLarge = true;
                    clean += src[i];
                    i++;
                } else if (ch === 95 && clean.length > 0 && i + 1 < n && isHexDigit(src.charCodeAt(i + 1))) {
                    i++;
                } else {
                    break;
                }
            }
            if (tooLarge) {
                errors.push({
                    message: 'Invalid hex literal',
                    hint: 'An integer holds 64 bits with a sign, so the largest hex literal is 0x7fffffffffffffff.',
                    start: baseOffset + start, end: baseOffset + i, line
                });
                push('NUM', start, i, 0n);
            } else if (clean.length === 0) {
                errors.push({ message: 'Empty hex literal', hint: 'Write hex digits after `0x`, as in `0xff`.', start: baseOffset + start, end: baseOffset + i, line });
                push('NUM', start, i, 0n);
            } else {
                push('NUM', start, i, BigInt('0x' + clean));
            }
            noteGluedName(start);
        } else if (c === 48 && (d === 111 || d === 79)) {
            const start = i;
            i += 2;
            let clean = '';
            let sig = 0;
            let tooLarge = false;
            while (i < n) {
                const ch = src.charCodeAt(i);
                if (isOctDigit(ch)) {
                    if (sig > 0 || ch !== 48) sig++;
                    if (sig > 21) tooLarge = true;
                    clean += src[i];
                    i++;
                } else if (ch === 95 && clean.length > 0 && i + 1 < n && isOctDigit(src.charCodeAt(i + 1))) {
                    i++;
                } else {
                    break;
                }
            }
            if (tooLarge) {
                errors.push({
                    message: 'Invalid octal literal',
                    hint: 'An integer holds 64 bits with a sign, so at most 21 octal digits.',
                    start: baseOffset + start, end: baseOffset + i, line
                });
                push('NUM', start, i, 0n);
            } else if (clean.length === 0) {
                errors.push({ message: 'Empty octal literal', hint: 'Write octal digits (0-7) after `0o`, as in `0o755`.', start: baseOffset + start, end: baseOffset + i, line });
                push('NUM', start, i, 0n);
            } else {
                push('NUM', start, i, BigInt('0o' + clean));
            }
            noteGluedName(start);
        } else if (isDigit(c)) {
            const start = i;
            let clean = '';
            while (i < n) {
                const ch = src.charCodeAt(i);
                if (isDigit(ch)) {
                    clean += src[i];
                    i++;
                } else if (ch === 95 && i + 1 < n && isDigit(src.charCodeAt(i + 1))) {
                    i++;
                } else {
                    break;
                }
            }
            const intEnd = i;
            const floatDot = i + 1 < n && src.charCodeAt(i) === 46 && isDigit(src.charCodeAt(i + 1));
            const floatExp = i < n && (src.charCodeAt(i) === 101 || src.charCodeAt(i) === 69);
            if (floatDot || floatExp) {
                let bad = false;
                let fclean = clean;
                if (floatDot) {
                    fclean += '.';
                    i++;
                    while (i < n) {
                        const ch = src.charCodeAt(i);
                        if (isDigit(ch)) {
                            fclean += src[i];
                            i++;
                        } else if (ch === 95 && i + 1 < n && isDigit(src.charCodeAt(i + 1))) {
                            i++;
                        } else {
                            break;
                        }
                    }
                }
                if (i < n && (src.charCodeAt(i) === 101 || src.charCodeAt(i) === 69)) {
                    fclean += src[i];
                    i++;
                    if (i < n && (src.charCodeAt(i) === 43 || src.charCodeAt(i) === 45)) {
                        fclean += src[i];
                        i++;
                    }
                    const expStart = i;
                    let expDigits = 0;
                    while (i < n) {
                        const ch = src.charCodeAt(i);
                        if (isDigit(ch)) {
                            fclean += src[i];
                            expDigits++;
                            i++;
                        } else if (ch === 95 && expDigits > 0 && i + 1 < n && isDigit(src.charCodeAt(i + 1))) {
                            i++;
                        } else {
                            break;
                        }
                    }
                    if (expStart === i) {
                        bad = true;
                        errors.push({
                            message: "Float exponent has no digits in '" + src.slice(start, i) + "'",
                            hint: 'A number directly followed by `e` is read as a float with an exponent, as in `1e3`.',
                            start: baseOffset + start, end: baseOffset + i, line
                        });
                    }
                }
                push('FNUM', start, i, fclean);
                if (!bad) noteGluedName(start);
            } else {
                const value = BigInt(clean);
                if (value > I64_MAX) {
                    errors.push({
                        message: "Invalid integer literal '" + clean + "'",
                        hint: 'The largest integer is 9223372036854775807.',
                        start: baseOffset + start, end: baseOffset + intEnd, line
                    });
                    push('NUM', start, intEnd, 0n);
                } else {
                    push('NUM', start, intEnd, value);
                }
                noteGluedName(start);
            }
        } else if (c === 34) {
            const start = i;
            const startLine = line;
            i++;
            let out = '';
            while (i < n && src.charCodeAt(i) !== 34) {
                if (src.charCodeAt(i) === 92 && i + 1 < n) {
                    out += readStringEscape();
                } else {
                    if (src.charCodeAt(i) === 10) line++;
                    out += src[i];
                    i++;
                }
            }
            if (i >= n) {
                errors.push({
                    message: 'Unterminated string starting',
                    hint: 'This string is opened on line ' + startLine + ' and never closed.',
                    start: baseOffset + start,
                    end: baseOffset + Math.min(n, start + 1),
                    line: startLine
                });
                tokens.push({ kind: 'STR', text: src.slice(start, n), value: out, start: baseOffset + start, end: baseOffset + n, line: startLine });
            } else {
                i++;
                tokens.push({ kind: 'STR', text: src.slice(start, i), value: out, start: baseOffset + start, end: baseOffset + i, line: startLine });
            }
        } else if (c === 102 && d === 34) {
            const start = i;
            const startLine = line;
            i += 2;
            const parts: FStrPart[] = [];
            let lit = '';
            let litStart = i;
            let unterminatedExpr = false;
            const flushLit = (endIdx: number): void => {
                if (lit.length > 0) {
                    parts.push({ kind: 'lit', value: lit, start: baseOffset + litStart, end: baseOffset + endIdx });
                    lit = '';
                }
            };
            while (i < n && src.charCodeAt(i) !== 34) {
                const ch = src.charCodeAt(i);
                if (ch === 92 && i + 1 < n) {
                    lit += readStringEscape();
                } else if (ch === 123 && i + 1 < n && src.charCodeAt(i + 1) === 123) {
                    lit += '{';
                    i += 2;
                } else if (ch === 125 && i + 1 < n && src.charCodeAt(i + 1) === 125) {
                    lit += '}';
                    i += 2;
                } else if (ch === 125) {
                    errors.push({
                        message: "Single '}' in f-string",
                        hint: 'Write `}}` for a literal `}` inside an f-string.',
                        start: baseOffset + i, end: baseOffset + i + 1, line
                    });
                    i++;
                } else if (ch === 123) {
                    flushLit(i);
                    const braceStart = i;
                    const exprLine = line;
                    i++;
                    const exprStart = i;
                    if (!skipBalancedFExpr()) {
                        unterminatedExpr = true;
                        errors.push({
                            message: 'Unterminated expression in f-string',
                            hint: 'Close the `{` expression with `}`.',
                            start: baseOffset + braceStart, end: baseOffset + braceStart + 1, line: exprLine
                        });
                        parts.push({
                            kind: 'expr',
                            text: src.slice(exprStart, n),
                            start: baseOffset + exprStart,
                            end: baseOffset + n,
                            line: exprLine
                        });
                        break;
                    }
                    const format = formatAt;
                    const wholeEnd = i;
                    const exprEnd = format < 0 ? wholeEnd : format;
                    i++;
                    const exprText = src.slice(exprStart, exprEnd);
                    if (/^[ \t\r\n]*$/.test(exprText)) {
                        errors.push({
                            message: 'Empty expression in f-string',
                            hint: 'Put an expression inside `{...}`, or write `{{}}` for literal braces.',
                            start: baseOffset + braceStart, end: baseOffset + exprEnd + 1, line: exprLine
                        });
                    }
                    parts.push({
                        kind: 'expr',
                        text: exprText,
                        start: baseOffset + exprStart,
                        end: baseOffset + exprEnd,
                        line: exprLine
                    });
                    if (format >= 0) readFormat(format + 1, wholeEnd, line, parts);
                    litStart = i;
                } else {
                    if (ch === 10) line++;
                    lit += src[i];
                    i++;
                }
            }
            flushLit(i);
            if (i >= n) {
                if (!unterminatedExpr) {
                    errors.push({
                        message: 'Unterminated string starting',
                        hint: 'This f-string is opened on line ' + startLine + ' and never closed.',
                        start: baseOffset + start,
                        end: baseOffset + Math.min(n, start + 2),
                        line: startLine
                    });
                }
                tokens.push({
                    kind: 'FSTR', text: src.slice(start, n), fparts: parts,
                    start: baseOffset + start, end: baseOffset + n, line: startLine
                });
            } else {
                i++;
                tokens.push({
                    kind: 'FSTR', text: src.slice(start, i), fparts: parts,
                    start: baseOffset + start, end: baseOffset + i, line: startLine
                });
            }
        } else if (isAlpha(c)) {
            const start = i;
            while (i < n && isAlnum(src.charCodeAt(i))) i++;
            const word = src.slice(start, i);
            const kind = KEYWORD_KINDS[word];
            push(Object.prototype.hasOwnProperty.call(KEYWORD_KINDS, word) ? kind : 'ID', start, i, word);
        } else {
            const three = src.slice(i, i + 3);
            if (Object.prototype.hasOwnProperty.call(TRIPLE, three)) {
                push(TRIPLE[three], i, i + 3);
                i += 3;
            } else {
                const two = src.slice(i, i + 2);
                if (Object.prototype.hasOwnProperty.call(DOUBLE, two)) {
                    push(DOUBLE[two], i, i + 2);
                    i += 2;
                } else {
                    const one = src[i];
                    if (Object.prototype.hasOwnProperty.call(SINGLE, one)) {
                        push(SINGLE[one], i, i + 1);
                        i++;
                    } else {
                        const cp = src.codePointAt(i) ?? c;
                        const ch = String.fromCodePoint(cp);
                        errors.push({
                            message: "Unexpected character '" + ch + "'",
                            hint: unexpectedCharHint(src, i),
                            start: baseOffset + i,
                            end: baseOffset + i + ch.length,
                            line
                        });
                        i += ch.length;
                    }
                }
            }
        }
    }
    tokens.push({ kind: 'EOF', text: '', start: baseOffset + n, end: baseOffset + n, line });

    return { tokens, comments, errors, warnings, lineStarts, header };

    function noteGluedName(start: number): void {
        if (i >= n || !isAlpha(src.charCodeAt(i))) return;
        let j = i;
        while (j < n && isAlnum(src.charCodeAt(j))) j++;
        const num = src.slice(start, i);
        const word = src.slice(i, j);
        if (isKeyword(word)) return;
        warnings.push({
            message: "'" + num + word + "' is read as the number " + num + " followed by the name '" + word + "'",
            hint: 'Put a space or an operator between them.',
            start: baseOffset + start,
            end: baseOffset + j,
            line,
            severity: 'warning'
        });
    }
}

/** 0-based line and column of an offset. */
export function positionAt(lineStarts: number[], offset: number): { line: number; character: number } {
    let lo = 0;
    let hi = lineStarts.length - 1;
    while (lo < hi) {
        const mid = (lo + hi + 1) >> 1;
        if (lineStarts[mid] <= offset) lo = mid; else hi = mid - 1;
    }
    return { line: lo, character: offset - lineStarts[lo] };
}

export function offsetAt(lineStarts: number[], srcLength: number, line: number, character: number): number {
    if (line < 0) return 0;
    if (line >= lineStarts.length) return srcLength;
    const start = lineStarts[line];
    const end = line + 1 < lineStarts.length ? lineStarts[line + 1] : srcLength;
    return Math.max(start, Math.min(start + character, end));
}
