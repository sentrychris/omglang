// Hover, completion and signature help.

import * as fs from 'fs';
import * as path from 'path';
import {
    CompletionItem, CompletionItemKind, Hover, MarkupKind,
    ParameterInformation, Position, Range, SignatureHelp, SignatureInformation
} from 'vscode-languageserver/node';

import { FileAnalysis, Sym } from './analysis';
import { BUILTINS, BuiltinDoc, RAISERS, RAW_OPS, RESERVED_GLOBALS, callable, rawOp } from './builtins';
import { Inference, Resolved, Value } from './infer';
import { HEADER_DOC, OPERATOR_DOCS, keywordDoc } from './language';
import { Token, isKeyword, offsetAt, positionAt, tokenize } from './lexer';
import { ERROR_KINDS } from './parser';
import {
    builtinMarkdown, globalMarkdown, intLiteralMarkdown, keywordMarkdown, operatorMarkdown,
    paramDocOf, paramLabel, rawOpMarkdown, resolvedMarkdown, signatureOf, symbolMarkdown
} from './render';
import { Workspace, uriToPath } from './workspace';

export function toOffset(file: FileAnalysis, pos: Position): number {
    return offsetAt(file.lex.lineStarts, file.text.length, pos.line, pos.character);
}

export function toRange(file: FileAnalysis, start: number, end: number): Range {
    return Range.create(positionAt(file.lex.lineStarts, start), positionAt(file.lex.lineStarts, end));
}

function md(value: string): { kind: 'markdown'; value: string } {
    return { kind: MarkupKind.Markdown, value };
}

// ---- Hover ------------------------------------------------------------------

function tokenAtIn(toks: Token[], offset: number): Token | undefined {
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

function tokenIndexBeforeIn(toks: Token[], offset: number): number {
    let lo = 0;
    let hi = toks.length - 1;
    let ans = -1;
    while (lo <= hi) {
        const mid = (lo + hi) >> 1;
        if (toks[mid].start < offset) { ans = mid; lo = mid + 1; } else { hi = mid - 1; }
    }
    return ans;
}

/** Drill into nested `f"{...}"` expressions to the innermost token stream covering `offset`. */
function fstrSubTokens(file: FileAnalysis, offset: number): { toks: Token[]; inLiteral: boolean } | undefined {
    const fstr = file.fstrAt(offset);
    if (!fstr) return undefined;
    if (!fstr.part) return { toks: [], inLiteral: true };
    let part = fstr.part;
    for (;;) {
        const sub = tokenize(part.text, { offset: part.start, startLine: part.line, stripHeader: false });
        const subTok = tokenAtIn(sub.tokens, offset) ?? tokenAtIn(sub.tokens, offset - 1);
        if (subTok && subTok.kind === 'FSTR' && offset > subTok.start && offset < subTok.end) {
            const inner = (subTok.fparts ?? []).find((p) => p.kind === 'expr' && offset >= p.start && offset <= p.end);
            if (!inner || inner.kind !== 'expr') return { toks: [], inLiteral: true };
            part = inner;
            continue;
        }
        return { toks: sub.tokens, inLiteral: false };
    }
}

export function hover(ws: Workspace, file: FileAnalysis, pos: Position): Hover | null {
    const offset = toOffset(file, pos);
    const header = file.lex.header;
    if (header && offset >= header.start && offset <= header.end) {
        return { contents: md(HEADER_DOC), range: toRange(file, header.start, header.end) };
    }
    if (file.commentAt(offset)) return null;

    const occ = file.occurrenceAt(offset);
    if (occ) {
        const r = ws.infer.resolve(file, occ);
        if (r) {
            const text = resolvedMarkdown(ws.infer, r, file);
            if (text) return { contents: md(text), range: toRange(file, occ.start, occ.end) };
        }
        if (occ.target.t !== 'unresolved' && occ.target.t !== 'member') return null;
    }

    let toks = file.lex.tokens;
    let tok = file.tokenAt(offset) ?? file.tokenAt(offset - 1);
    if (!tok) return null;
    if (tok.kind === 'FSTR') {
        const sub = fstrSubTokens(file, offset);
        if (!sub || sub.inLiteral) return null;
        toks = sub.toks;
        tok = tokenAtIn(toks, offset) ?? tokenAtIn(toks, offset - 1);
        if (!tok) return null;
    }
    const range = toRange(file, tok.start, tok.end);
    if (tok.kind === 'STR') {
        // The path of an import says what the alias does.
        for (const imp of file.imports) {
            const node = imp.node;
            if (node && node.type === 'import' && offset >= node.pathSpan.start && offset <= node.pathSpan.end) {
                return { contents: md(symbolMarkdown(ws.infer, imp, file)), range };
            }
        }
        return null;
    }
    if (tok.kind === 'ID') {
        // Code that did not parse: fall back to the name alone.
        const i = toks.indexOf(tok);
        const afterDot = i > 0 && toks[i - 1].kind === 'DOT';
        if (afterDot) {
            const names = chainBeforeTokens(toks, i);
            if (names) {
                const got = ws.infer.chain(file, names, offset);
                const text = got.resolved ? resolvedMarkdown(ws.infer, got.resolved, file) : undefined;
                if (text) return { contents: md(text), range };
            }
            return null;
        }
        const r = ws.infer.resolveTarget(file, file.lookup(tok.text, offset));
        const text = r ? resolvedMarkdown(ws.infer, r, file) : undefined;
        return text ? { contents: md(text), range } : null;
    }
    if (isKeyword(tok.text)) {
        const doc = keywordDoc(tok.text);
        return doc ? { contents: md(keywordMarkdown(doc)), range } : null;
    }
    if (tok.kind === 'NUM' && typeof tok.value === 'bigint') {
        return { contents: md(intLiteralMarkdown(tok.text, tok.value)), range };
    }
    const op = OPERATOR_DOCS[tok.kind];
    if (op) return { contents: md(operatorMarkdown(op)), range };
    return null;
}

/** The names of `a.b.c` (or `self.a`, `super.m`) ending at token `i`, or undefined when it is not a plain chain. */
function chainBeforeTokens(toks: Token[], i: number): string[] | undefined {
    const names: string[] = [toks[i].text];
    let j = i - 1;
    while (j >= 1 && toks[j].kind === 'DOT') {
        const pk = toks[j - 1].kind;
        if (pk !== 'ID' && pk !== 'SELF' && pk !== 'SUPER') return undefined;
        names.unshift(toks[j - 1].text);
        if (pk === 'SELF' || pk === 'SUPER') break;
        j -= 2;
    }
    return names;
}

// ---- Completion -------------------------------------------------------------

const STATEMENT_KEYWORDS = ['alloc', 'proc', 'class', 'if', 'match', 'loop', 'for', 'try', 'import', 'emit', 'facts', 'return', 'break', 'continue', 'defer'];
const EXPRESSION_KEYWORDS = ['true', 'false', 'none', 'not', 'and', 'or', 'in', 'is', 'proc'];
const DECLARING: ReadonlySet<string> = new Set(['ALLOC', 'FUNC', 'CLASS', 'FOR', 'EXCEPT', 'AS']);

export function completion(ws: Workspace, file: FileAnalysis, pos: Position): CompletionItem[] {
    const offset = toOffset(file, pos);
    if (file.commentAt(offset)) return [];
    const header = file.lex.header;
    if (header && offset > header.start && offset <= header.end) return [];

    let toks = file.lex.tokens;
    let inFStrExpr = false;

    const str = file.stringAt(offset);
    if (str) {
        const si = toks.indexOf(str);
        if (si > 0 && toks[si - 1].kind === 'IMPORT') return importPathItems(ws, file, str, offset);
        return [];
    }

    const fsub = fstrSubTokens(file, offset);
    if (fsub) {
        if (fsub.inLiteral) return [];
        toks = fsub.toks;
        inFStrExpr = true;
    }

    // `before`: the last whole token to the left of whatever is being typed.
    let bi = tokenIndexBeforeIn(toks, offset);
    if (bi >= 0) {
        const t = toks[bi];
        const word = t.kind === 'ID' || isKeyword(t.text);
        if (word && offset <= t.end) bi--;
    }
    const before: Token | undefined = bi >= 0 ? toks[bi] : undefined;
    const kind = before?.kind;

    if (kind === 'DOT') {
        if (bi < 1) return [];
        const prevKind = toks[bi - 1].kind;
        if (prevKind === 'SUPER') {
            const sc = file.selfClassAt(offset);
            if (!sc || !sc.allowSuper) return [];
            const parent = ws.infer.parentOf(sc.cls, 0);
            if (!parent) return [];
            const { methods } = ws.infer.instanceMembers(parent);
            const items: CompletionItem[] = [];
            for (const sym of methods.values()) items.push(symbolItem(ws.infer, sym, file, '0'));
            return items;
        }
        if (prevKind !== 'ID' && prevKind !== 'SELF') return [];
        const names = chainBeforeTokens(toks, bi - 1);
        if (!names) return [];
        const got = ws.infer.chain(file, names, offset);
        return memberItems(ws.infer, got.value, file);
    }
    if (kind === 'NUM' || kind === 'FNUM') {
        if (before && before.end === offset) return [];
    }
    if (kind === 'STATIC') {
        return ['alloc', 'proc'].map((kw) => {
            const doc = keywordDoc(kw);
            return {
                label: kw,
                kind: CompletionItemKind.Keyword,
                detail: doc?.syntax,
                documentation: doc ? md(keywordMarkdown(doc)) : undefined,
                sortText: '0' + kw
            };
        });
    }
    if (kind && DECLARING.has(kind)) return [];
    if (inExceptKinds(toks, bi)) {
        return kindsOfErrors(file).map((name) => ({ label: name, kind: CompletionItemKind.EnumMember, detail: 'kind of error' }));
    }
    if (kind === 'IMPORT') return [];
    if (kind === 'STR' && bi >= 1 && toks[bi - 1].kind === 'IMPORT') {
        return [{ label: 'as', kind: CompletionItemKind.Keyword, documentation: md(keywordMarkdown(keywordDoc('as')!)) }];
    }
    if (kind === 'ID' && bi >= 1 && toks[bi - 1].kind === 'CLASS') {
        const doc = keywordDoc('extends')!;
        return [{ label: 'extends', kind: CompletionItemKind.Keyword, detail: doc.syntax, documentation: md(keywordMarkdown(doc)) }];
    }
    if (afterForTarget(toks, bi)) {
        return [{ label: 'in', kind: CompletionItemKind.Keyword, documentation: md(keywordMarkdown(keywordDoc('in')!)) }];
    }
    if (kind === 'COMMA' && bi >= 1 && afterForTarget(toks, bi - 1)) {
        return [];
    }
    if (inParameterList(toks, bi)) return [];
    if (inDestrDecl(toks, bi)) return [];

    const out: CompletionItem[] = [];
    const atStatement = !inFStrExpr && (before === undefined || kind === 'NL' || kind === 'LBRACE' || kind === 'RBRACE');
    if (atStatement && inClassBody(toks, bi)) {
        return ['alloc', 'proc', 'static'].map((kw) => {
            const doc = keywordDoc(kw);
            return {
                label: kw,
                kind: CompletionItemKind.Keyword,
                detail: doc?.syntax,
                documentation: doc ? md(keywordMarkdown(doc)) : undefined,
                sortText: '0' + kw
            };
        });
    }
    if (atStatement && inMatchBody(toks, bi)) {
        return ['case', 'else'].map((kw) => {
            const doc = keywordDoc(kw);
            return {
                label: kw,
                kind: CompletionItemKind.Keyword,
                detail: doc?.syntax,
                documentation: doc ? md(keywordMarkdown(doc)) : undefined,
                sortText: '0' + kw
            };
        });
    }
    const keywords = atStatement ? STATEMENT_KEYWORDS.slice() : EXPRESSION_KEYWORDS.slice();
    if (atStatement) {
        let prevSig = bi;
        while (prevSig >= 0 && toks[prevSig].kind === 'NL') prevSig--;
        if (prevSig >= 0 && toks[prevSig].kind === 'RBRACE') keywords.push('elif', 'else', 'except', 'finally');
    }
    const selfCtx = file.selfClassAt(offset);
    if (selfCtx) {
        keywords.push('self');
        if (selfCtx.allowSuper) keywords.push('super');
    }
    for (const kw of keywords) {
        const doc = keywordDoc(kw);
        out.push({
            label: kw,
            kind: CompletionItemKind.Keyword,
            detail: doc?.syntax,
            documentation: doc ? md(keywordMarkdown(doc)) : undefined,
            sortText: '4' + kw
        });
    }

    const seen = new Set<string>();
    for (const sym of file.visibleSymbols(offset)) {
        // The name being declared on this very line is not a candidate yet.
        if (offset >= sym.start && offset <= sym.end) continue;
        seen.add(sym.name);
        out.push(symbolItem(ws.infer, sym, file, sym.global ? '1' : '0'));
    }
    for (const name of compVarsFromTokens(toks, bi)) {
        if (seen.has(name)) continue;
        seen.add(name);
        out.push({
            label: name,
            kind: CompletionItemKind.Variable,
            detail: 'comprehension variable',
            sortText: '0' + name
        });
    }

    if (file.rawMode) {
        for (const r of RAW_OPS) {
            out.push({
                label: r.name, kind: CompletionItemKind.Function, detail: r.signature,
                documentation: md(rawOpMarkdown(r)), sortText: '3' + r.name
            });
        }
    } else {
        for (const b of [...BUILTINS, ...RAISERS]) {
            out.push(builtinItem(b, seen.has(b.name) ? '5' : '2'));
        }
    }
    for (const g of RESERVED_GLOBALS) {
        if (seen.has(g.name)) continue;
        out.push({
            label: g.name, kind: CompletionItemKind.Constant, detail: 'built-in global · ' + g.type,
            documentation: md(globalMarkdown(g)), sortText: '2' + g.name
        });
    }
    return out;
}

/** True when token `bi` ends the first or second target of a `for` header (`for x`, `for [a, b]`, `for i, [a, b]`). */
function afterForTarget(toks: Token[], bi: number): boolean {
    const stepBackTarget = (idx: number): number => {
        if (idx < 0) return -1;
        if (toks[idx].kind === 'ID') return idx - 1;
        if (toks[idx].kind === 'RBRACK') {
            let depth = 1;
            let j = idx - 1;
            while (j >= 0 && depth > 0) {
                if (toks[j].kind === 'RBRACK') depth++;
                else if (toks[j].kind === 'LBRACK') depth--;
                j--;
            }
            return depth === 0 ? j : -1;
        }
        return -1;
    };
    const before1 = stepBackTarget(bi);
    if (before1 < 0) return false;
    if (toks[before1].kind === 'FOR') return true;
    if (toks[before1].kind === 'COMMA') {
        const before2 = stepBackTarget(before1 - 1);
        return before2 >= 0 && toks[before2].kind === 'FOR';
    }
    return false;
}

/** Inside `proc name(a, b|` or `proc(a, b|`: these are new names. */
function inParameterList(toks: Token[], bi: number): boolean {
    let j = bi;
    while (j >= 0 && (toks[j].kind === 'ID' || toks[j].kind === 'COMMA' || toks[j].kind === 'NL')) j--;
    if (j < 1 || toks[j].kind !== 'LPAREN') return false;
    if (toks[j - 1].kind === 'FUNC') return true;
    return j >= 2 && toks[j - 1].kind === 'ID' && toks[j - 2].kind === 'FUNC';
}

/** Inside `alloc [a, [b, |]]` or `for [a, |]` : these are new variable names. */
function inDestrDecl(toks: Token[], bi: number): boolean {
    let j = bi;
    let open = 0;
    while (j >= 0) {
        const k = toks[j].kind;
        if (k === 'ID' || k === 'COMMA' || k === 'NL') {
            j--;
        } else if (k === 'RBRACK') {
            open--;
            j--;
        } else if (k === 'LBRACK') {
            open++;
            j--;
            if (open > 0 && j >= 0 && (toks[j].kind === 'ALLOC' || toks[j].kind === 'FOR')) return true;
        } else {
            return false;
        }
    }
    return false;
}

/** Behind the colon or a `|` of `except name: Kind | Kind`. */
function inExceptKinds(toks: Token[], bi: number): boolean {
    let j = bi;
    while (j >= 1 && toks[j].kind === 'PIPE' && toks[j - 1].kind === 'ID') j -= 2;
    return j >= 2 && toks[j].kind === 'COLON' && toks[j - 1].kind === 'ID' && toks[j - 2].kind === 'EXCEPT';
}

/** The kinds that the language raises, and those that `raise("Kind", ...)` makes in this file. */
function kindsOfErrors(file: FileAnalysis): string[] {
    const own = new Set<string>();
    for (const { call } of file.calls) {
        const first = call.args[0];
        if (call.callee.type === 'id' && call.callee.name === 'raise' && call.args.length === 2 && first.type === 'str'
            && !ERROR_KINDS.has(first.value)) {
            own.add(first.value);
        }
    }
    return [...[...own].sort(), ...ERROR_KINDS];
}

/** Directly inside a `class Name [extends Base] { ... }` body (not inside a method body). */
function inClassBody(toks: Token[], bi: number): boolean {
    let depth = 0;
    let lbrace = -1;
    for (let j = bi; j >= 0; j--) {
        const k = toks[j].kind;
        if (k === 'RBRACE') depth++;
        else if (k === 'LBRACE') {
            if (depth === 0) { lbrace = j; break; }
            depth--;
        }
    }
    if (lbrace <= 0) return false;
    let j = lbrace - 1;
    while (j >= 0 && toks[j].kind === 'NL') j--;
    let pDepth = 0;
    let bDepth = 0;
    while (j >= 0) {
        const k = toks[j].kind;
        if (k === 'RPAREN') pDepth++;
        else if (k === 'LPAREN') { if (pDepth > 0) pDepth--; else return false; }
        else if (k === 'RBRACK') bDepth++;
        else if (k === 'LBRACK') { if (bDepth > 0) bDepth--; else return false; }
        else if (pDepth === 0 && bDepth === 0) {
            if (k === 'CLASS') return true;
            if (k === 'EXTENDS' || k === 'ID' || k === 'DOT') { j--; continue; }
            return false;
        }
        j--;
    }
    return false;
}

/** Directly inside a `match subj { ... }` block (not inside a `case`/`else` body). */
function inMatchBody(toks: Token[], bi: number): boolean {
    let depth = 0;
    let lbrace = -1;
    for (let j = bi; j >= 0; j--) {
        const k = toks[j].kind;
        if (k === 'RBRACE') depth++;
        else if (k === 'LBRACE') {
            if (depth === 0) { lbrace = j; break; }
            depth--;
        }
    }
    if (lbrace <= 0) return false;
    let j = lbrace - 1;
    while (j >= 0 && toks[j].kind === 'NL') j--;
    let pDepth = 0;
    let bDepth = 0;
    while (j >= 0) {
        const k = toks[j].kind;
        if (k === 'RPAREN') pDepth++;
        else if (k === 'LPAREN') { if (pDepth > 0) pDepth--; else return false; }
        else if (k === 'RBRACK') bDepth++;
        else if (k === 'LBRACK') { if (bDepth > 0) bDepth--; else return false; }
        else if (pDepth === 0 && bDepth === 0) {
            if (k === 'MATCH') return true;
            if (k === 'NL' || k === 'LBRACE' || k === 'RBRACE' || STATEMENT_STARTERS.has(k)) return false;
        }
        j--;
    }
    return false;
}

/**
 * Comprehension loop variables visible at token index `bi`, recovered from the
 * token stream so completions still work while `[elem for v in iter if cond]`
 * or `{k: v for [a, b] in iter if cond}` is incomplete and does not parse yet.
 */
function compVarsFromTokens(toks: Token[], bi: number): string[] {
    const out: string[] = [];
    const readTarget = (p: number): { names: string[]; next: number } | undefined => {
        while (p < toks.length && toks[p].kind === 'NL') p++;
        if (p >= toks.length) return undefined;
        if (toks[p].kind === 'ID') return { names: toks[p].text === '_' ? [] : [toks[p].text], next: p + 1 };
        if (toks[p].kind === 'LBRACK') {
            const names: string[] = [];
            let depth = 1;
            p++;
            while (p < toks.length && depth > 0 && toks[p].kind !== 'EOF') {
                const tk = toks[p].kind;
                if (tk === 'LBRACK') depth++;
                else if (tk === 'RBRACK') depth--;
                else if (tk === 'ID' && toks[p].text !== '_') names.push(toks[p].text);
                p++;
            }
            return depth === 0 ? { names, next: p } : undefined;
        }
        return undefined;
    };
    const scanBracket = (openK: 'LBRACK' | 'LBRACE', closeK: 'RBRACK' | 'RBRACE'): void => {
        let depth = 0;
        for (let lb = bi; lb >= 0; lb--) {
            const k = toks[lb].kind;
            if (k === closeK) { depth++; continue; }
            if (k !== openK) continue;
            if (depth > 0) { depth--; continue; }
            let d = 0;
            let forIdx = -1;
            let ifIdx = -1;
            for (let j = lb + 1; j < toks.length && toks[j].kind !== 'EOF'; j++) {
                const tk = toks[j].kind;
                if (tk === 'LBRACK' || tk === 'LPAREN' || tk === 'LBRACE') { d++; continue; }
                if (tk === 'RBRACK' || tk === 'RPAREN' || tk === 'RBRACE') {
                    if (d === 0) break;
                    d--;
                    continue;
                }
                if (d !== 0) continue;
                if (tk === 'FOR' && forIdx < 0) forIdx = j;
                else if (tk === 'IF' && forIdx >= 0 && ifIdx < 0) ifIdx = j;
            }
            if (forIdx < 0) continue;
            const inElem = bi < forIdx;
            const inCond = ifIdx >= 0 && bi >= ifIdx;
            if (!inElem && !inCond) continue;
            const t1 = readTarget(forIdx + 1);
            if (!t1) continue;
            let p = t1.next;
            while (p < toks.length && toks[p].kind === 'NL') p++;
            const found = [...t1.names];
            if (p < toks.length && toks[p].kind === 'COMMA') {
                const t2 = readTarget(p + 1);
                if (t2) {
                    found.push(...t2.names);
                    p = t2.next;
                    while (p < toks.length && toks[p].kind === 'NL') p++;
                }
            }
            if (p < toks.length && toks[p].kind === 'IN') {
                out.push(...found);
            }
        }
    };
    scanBracket('LBRACK', 'RBRACK');
    scanBracket('LBRACE', 'RBRACE');
    return out;
}

function builtinItem(b: BuiltinDoc, sort: string): CompletionItem {
    return {
        label: b.name,
        kind: CompletionItemKind.Function,
        detail: b.signatures.join('  |  '),
        documentation: md(builtinMarkdown(b)),
        sortText: sort + b.name
    };
}

function symbolKind(sym: Sym): CompletionItemKind {
    switch (sym.kind) {
        case 'proc': return CompletionItemKind.Function;
        case 'class': return CompletionItemKind.Class;
        case 'method': return CompletionItemKind.Method;
        case 'field': return CompletionItemKind.Field;
        case 'import': return CompletionItemKind.Module;
        case 'param': return CompletionItemKind.Variable;
        default:
            return /^[A-Z][A-Z0-9_]*$/.test(sym.name) ? CompletionItemKind.Constant : CompletionItemKind.Variable;
    }
}

function symbolItem(infer: Inference, sym: Sym, from: FileAnalysis, sort: string): CompletionItem {
    let detail: string;
    switch (sym.kind) {
        case 'proc':
        case 'method': detail = signatureOf(sym); break;
        case 'class': detail = 'class ' + sym.name; break;
        case 'field': detail = (sym.isStatic ? 'static field' : 'field'); break;
        case 'import': detail = 'import "' + (sym.importPath ?? '') + '"'; break;
        case 'param': detail = 'parameter'; break;
        case 'loopvar': detail = 'loop variable'; break;
        case 'except': detail = 'caught error'; break;
        default: detail = sym.global ? 'global variable' : 'local variable';
    }
    return {
        label: sym.name,
        kind: symbolKind(sym),
        detail,
        documentation: md(symbolMarkdown(infer, sym, from)),
        sortText: sort + sym.name
    };
}

function memberItems(infer: Inference, container: Value | undefined, from: FileAnalysis): CompletionItem[] {
    if (!container) return [];
    const out: CompletionItem[] = [];
    if (container.k === 'module') {
        for (const sym of container.file.exports.values()) {
            const item = symbolItem(infer, sym, from, sym.kind === 'proc' || sym.kind === 'class' ? '0' : '1');
            if (sym.name.startsWith('_')) item.sortText = '9' + sym.name;
            out.push(item);
        }
    } else if (container.k === 'dict') {
        for (const fld of container.fields.values()) {
            const v = fld.value ? infer.valueOf(fld.file, fld.value, 0) : undefined;
            const r: Resolved = { k: 'field', field: fld, frozen: container.frozen };
            out.push({
                label: fld.name,
                kind: v && v.k === 'proc' ? CompletionItemKind.Method : CompletionItemKind.Field,
                detail: v && v.k === 'proc' ? signatureOf(v.sym) : 'dict entry',
                documentation: md(resolvedMarkdown(infer, r, from) ?? ''),
                sortText: '0' + fld.name
            });
        }
    } else if (container.k === 'class') {
        for (const sym of infer.staticMembers(container.info).values()) {
            out.push(symbolItem(infer, sym, from, sym.kind === 'method' ? '0' : '1'));
        }
    } else if (container.k === 'instance') {
        const { methods, declaredFields, dynamicFields } = infer.instanceMembers(container.info);
        for (const [name, sym] of methods) {
            if (name === 'init') continue;
            out.push(symbolItem(infer, sym, from, '0'));
        }
        for (const sym of declaredFields.values()) {
            out.push(symbolItem(infer, sym, from, '1'));
        }
        for (const fld of dynamicFields.values()) {
            const r: Resolved = { k: 'field', field: fld, frozen: false };
            out.push({
                label: fld.name,
                kind: CompletionItemKind.Field,
                detail: 'field of ' + container.info.sym.name,
                documentation: md(resolvedMarkdown(infer, r, from) ?? ''),
                sortText: '1' + fld.name
            });
        }
    }
    return out;
}

function importPathItems(ws: Workspace, file: FileAnalysis, str: Token, offset: number): CompletionItem[] {
    const self = uriToPath(file.uri);
    if (!self) return [];
    const typed = file.text.slice(str.start + 1, offset);
    const slash = typed.lastIndexOf('/');
    const dirPart = slash >= 0 ? typed.slice(0, slash + 1) : '';
    const start = str.start + 1 + dirPart.length;
    // Replace up to the closing quote, or to the cursor in an open string.
    const closed = str.end - str.start >= 2 && file.text[str.end - 1] === '"';
    let end = closed ? str.end - 1 : offset;
    const nl = file.text.indexOf('\n', offset);
    if (nl >= 0 && nl < end) end = offset;
    const range = toRange(file, start, end);

    if (typed.startsWith('std/')) {
        const sub = dirPart.slice(4);
        const seen = new Set<string>();
        const out: CompletionItem[] = [];
        for (const stdDir of ws.stdDirs(file)) {
            const dir = path.resolve(stdDir, sub);
            let names: fs.Dirent[];
            try {
                names = fs.readdirSync(dir, { withFileTypes: true });
            } catch {
                continue;
            }
            for (const d of names) {
                if (d.name.startsWith('.') || !d.isFile() || !d.name.endsWith('.omg')) continue;
                const modName = d.name.slice(0, -4);
                if (seen.has(modName)) continue;
                seen.add(modName);
                out.push({
                    label: modName,
                    kind: CompletionItemKind.Module,
                    detail: 'std/' + sub + d.name,
                    textEdit: { range, newText: modName },
                    sortText: '0' + modName
                });
            }
        }
        return out;
    }

    const dir = path.resolve(path.dirname(self), dirPart);
    let names: fs.Dirent[];
    try {
        names = fs.readdirSync(dir, { withFileTypes: true });
    } catch {
        return [];
    }
    const out: CompletionItem[] = [];
    for (const d of names) {
        if (d.name.startsWith('.')) continue;
        if (d.isDirectory()) {
            if (d.name === 'node_modules') continue;
            out.push({
                label: d.name + '/', kind: CompletionItemKind.Folder,
                textEdit: { range, newText: d.name + '/' },
                command: { title: 'Suggest', command: 'editor.action.triggerSuggest' },
                sortText: '1' + d.name
            });
        } else if (d.name.endsWith('.omg') && path.join(dir, d.name) !== self) {
            out.push({
                label: d.name, kind: CompletionItemKind.File,
                textEdit: { range, newText: d.name }, sortText: '0' + d.name
            });
        }
    }
    if (dirPart === '' && !out.some((i) => i.label === 'std/') && ws.stdDirs(file).length > 0) {
        out.push({
            label: 'std/', kind: CompletionItemKind.Folder,
            detail: 'OMG standard library',
            textEdit: { range, newText: 'std/' },
            command: { title: 'Suggest', command: 'editor.action.triggerSuggest' },
            sortText: '1std'
        });
    }
    if (dirPart === '' || /^(\.\.\/)*$/.test(dirPart)) {
        out.push({
            label: '../', kind: CompletionItemKind.Folder,
            textEdit: { range, newText: '../' },
            command: { title: 'Suggest', command: 'editor.action.triggerSuggest' },
            sortText: '2'
        });
    }
    return out;
}

// ---- Signature help -----------------------------------------------------------

const STATEMENT_STARTERS: ReadonlySet<string> = new Set([
    'ALLOC', 'EMIT', 'FACTS', 'IMPORT', 'IF', 'ELIF', 'ELSE', 'MATCH', 'CASE', 'LOOP', 'FOR', 'BREAK', 'CONTINUE',
    'FUNC', 'CLASS', 'EXTENDS', 'STATIC', 'RETURN', 'TRY', 'EXCEPT', 'FINALLY', 'ASSIGN',
    'PLUS_ASSIGN', 'MINUS_ASSIGN', 'STAR_ASSIGN', 'SLASH_ASSIGN', 'DSLASH_ASSIGN',
    'PERCENT_ASSIGN', 'AMP_ASSIGN', 'PIPE_ASSIGN', 'CARET_ASSIGN', 'SHL_ASSIGN', 'SHR_ASSIGN',
    'EOF'
]);

/** The call the offset is inside of: where its `(` is and how many commas precede the offset. */
function enclosingCall(toks: Token[], offset: number): { paren: number; commas: number } | undefined {
    let depth = 0;
    let commas = 0;
    let steps = 0;
    for (let j = tokenIndexBeforeIn(toks, offset); j >= 0 && steps < 2000; j--, steps++) {
        const t = toks[j];
        // A closer the cursor sits right after still encloses nothing.
        if (t.end > offset && t.kind !== 'STR' && t.kind !== 'FSTR') continue;
        switch (t.kind) {
            case 'RPAREN': case 'RBRACK': case 'RBRACE':
                depth++;
                break;
            case 'LBRACK': case 'LBRACE':
                if (depth === 0) commas = 0; else depth--;
                break;
            case 'LPAREN':
                if (depth === 0) return { paren: j, commas };
                depth--;
                break;
            case 'COMMA':
                if (depth === 0) commas++;
                break;
            default:
                if (depth === 0 && STATEMENT_STARTERS.has(t.kind)) return undefined;
        }
    }
    return undefined;
}

export function signatureHelp(ws: Workspace, file: FileAnalysis, pos: Position): SignatureHelp | null {
    const offset = toOffset(file, pos);
    if (file.commentAt(offset)) return null;
    let toks = file.lex.tokens;
    let found: { paren: number; commas: number } | undefined;
    const fsub = fstrSubTokens(file, offset);
    if (fsub && !fsub.inLiteral) {
        found = enclosingCall(fsub.toks, offset);
        if (found) toks = fsub.toks;
    }
    if (!found) found = enclosingCall(toks, offset);
    if (!found) return null;
    const ci = found.paren - 1;
    if (ci < 0 || toks[ci].kind !== 'ID') return null;
    if (ci >= 1 && toks[ci - 1].kind === 'FUNC') return null;
    const names = chainBeforeTokens(toks, ci);
    if (!names) return null;
    const active = found.commas;

    if (names.length === 1) {
        const name = names[0];
        // The compiler's order: a builtin name called is the builtin.
        const raw = file.rawMode ? rawOp(name) : undefined;
        if (raw) {
            const params = raw.signature.slice(raw.signature.indexOf('(') + 1, -1).split(',').map((s) => s.trim()).filter((s) => s !== '');
            return {
                signatures: [makeSignature(raw.name, params, raw.summary, () => undefined)],
                activeSignature: 0,
                activeParameter: Math.min(active, Math.max(0, params.length - 1))
            };
        }
        const b = file.rawMode ? undefined : callable(name);
        if (b) return builtinSignatures(b, active);
    }

    const got = ws.infer.chain(file, names, toks[ci].start);
    const v = got.value;
    if (!v) return null;
    if (v.k === 'class') {
        const initInfo = ws.infer.classInit(v.info, 0);
        const sym = initInfo.method;
        if (!sym && initInfo.unknownParent) return null;
        const params = (sym?.params ?? []).map(paramLabel);
        const doc = sym?.doc ? stripParamLines(sym.doc) : v.info.sym.doc;
        return {
            signatures: [makeSignature(v.info.sym.name, params, doc, (p) => (sym ? paramDocOf(sym, p) : undefined))],
            activeSignature: 0,
            activeParameter: Math.min(active, Math.max(0, params.length - 1))
        };
    }
    let sym: Sym | undefined;
    if (v.k === 'proc') {
        sym = v.sym;
    } else if (v.k === 'instance') {
        sym = ws.infer.instanceMethod(v.info, '__call__', 0);
    }
    if (!sym) return null;
    const params = (sym.params ?? []).map(paramLabel);
    const label = names[names.length - 1] === sym.name ? sym.name : names[names.length - 1];
    const doc = sym.doc ? stripParamLines(sym.doc) : undefined;
    return {
        signatures: [makeSignature(label, params, doc, (p) => paramDocOf(sym, p))],
        activeSignature: 0,
        activeParameter: Math.min(active, Math.max(0, params.length - 1))
    };
}

function stripParamLines(doc: string): string {
    return doc.split('\n').filter((l) => !/^- `[A-Za-z_][A-Za-z0-9_]*`: /.test(l)).join('\n').trim();
}

function makeSignature(
    name: string, params: string[], doc: string | undefined, paramDocFor: (p: string) => string | undefined
): SignatureInformation {
    let label = name + '(';
    const infos: ParameterInformation[] = [];
    params.forEach((p, i) => {
        if (i > 0) label += ', ';
        const start = label.length;
        label += p;
        const d = paramDocFor(p.split(':')[0].trim());
        infos.push({ label: [start, label.length], documentation: d ? md(d) : undefined });
    });
    label += ')';
    return { label, documentation: doc ? md(doc) : undefined, parameters: infos };
}

function builtinSignatures(b: BuiltinDoc, active: number): SignatureHelp {
    const signatures: SignatureInformation[] = [];
    let chosen = -1;
    b.signatures.forEach((sig, i) => {
        const inside = sig.slice(sig.indexOf('(') + 1, -1).trim();
        const names = inside === '' ? [] : inside.split(',').map((s) => s.trim());
        const summary = b.summary + (b.returns ? '\n\n**Returns** ' + b.returns.charAt(0).toLowerCase() + b.returns.slice(1) : '');
        signatures.push(makeSignature(b.name, names, summary, (p) => b.params.find((x) => x.name === p)?.doc));
        if (chosen < 0 && active < Math.max(1, names.length)) chosen = i;
    });
    if (chosen < 0) chosen = signatures.length - 1;
    const count = signatures[chosen].parameters?.length ?? 0;
    return {
        signatures,
        activeSignature: chosen,
        activeParameter: Math.min(active, Math.max(0, count - 1))
    };
}
