// The colours of OMG code, as VS Code finds them: the grammar of the extension, run by the
// same engine.

import * as fs from 'node:fs';
import * as path from 'node:path';

import * as oniguruma from 'vscode-oniguruma';
import * as textmate from 'vscode-textmate';

export const VSCODE = path.resolve(__dirname, '..', '..');
export const REPO = path.resolve(VSCODE, '..');

export async function grammars(): Promise<{ grammar: textmate.IGrammar; markdown: textmate.IGrammar }> {
    const wasm = fs.readFileSync(require.resolve('vscode-oniguruma/release/onig.wasm'));
    await oniguruma.loadWASM(wasm.buffer.slice(wasm.byteOffset, wasm.byteOffset + wasm.byteLength) as ArrayBuffer);
    const files: Record<string, string> = {
        'source.omg': 'omg.tmLanguage.json',
        'markdown.omg.codeblock': 'omg.markdown-injection.tmLanguage.json'
    };
    const registry = new textmate.Registry({
        onigLib: Promise.resolve({
            createOnigScanner: (patterns: string[]) => new oniguruma.OnigScanner(patterns),
            createOnigString: (s: string) => new oniguruma.OnigString(s)
        }),
        loadGrammar: async (scope: string) => {
            if (scope === 'text.html.markdown') {
                // A stand-in for VS Code's Markdown grammar: plain text for the injection to land in.
                return textmate.parseRawGrammar(JSON.stringify({ scopeName: scope, patterns: [] }), 'markdown.json');
            }
            const file = files[scope];
            if (!file) return null;
            const p = path.join(VSCODE, 'syntaxes', file);
            return textmate.parseRawGrammar(fs.readFileSync(p, 'utf8'), p);
        },
        getInjections: (scope: string) => (scope === 'text.html.markdown' ? ['markdown.omg.codeblock'] : undefined)
    });
    return {
        grammar: (await registry.loadGrammar('source.omg')) as textmate.IGrammar,
        markdown: (await registry.loadGrammar('text.html.markdown')) as textmate.IGrammar
    };
}

export interface Tok {
    line: number;
    text: string;
    scopes: string;
}

export function tokenize(source: string, g: textmate.IGrammar): Tok[] {
    const out: Tok[] = [];
    let stack = textmate.INITIAL;
    source.split('\n').forEach((line, i) => {
        const r = g.tokenizeLine(line, stack);
        for (const t of r.tokens) {
            const text = line.slice(t.startIndex, t.endIndex);
            if (text.trim() !== '') out.push({ line: i + 1, text, scopes: t.scopes.slice(1).join(' ') });
        }
        stack = r.ruleStack;
    });
    return out;
}
