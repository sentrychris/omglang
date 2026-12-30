// Makes cases for edit.js: texts out of real code, changed at random, carets, commands.
//     node edit_cases.mjs SEED COUNT KINDS [LANGUAGES] > cases.json      KINDS: all, or some of the names in `kinds` below, with commas between
// The texts come from the files in this repository and the small ones below, which are ours.
import fs from 'node:fs';
import path from 'node:path';
const root = path.resolve(path.dirname(new URL(import.meta.url).pathname), '../../..');
let state = +process.argv[2] || 1;
const rnd = () => { state = (state + 0x6D2B79F5) | 0; let t = Math.imul(state ^ (state >>> 15), 1 | state); t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t; return ((t ^ (t >>> 14)) >>> 0) / 4294967296; };       // the same cases for the same seed
const int = (n) => Math.floor(rnd() * n), of = (list) => list[int(list.length)], maybe = (p) => rnd() < p;
const file = (p) => fs.readFileSync(path.join(root, p), 'utf8');
const texts = {
  javascript: [file('src/runtime/omg_rt.js'), `/**\n * Adds.\n * @param {number} a\n */\nfunction add(a, b) {\n    // both\n    const list = [a, b, 'x', "y", \`z\${a}\`];\n    if (a > b && list.length)\n        return a;\n    else if (b) {\n        return { a, b: [1, 2, { c: 3 }] };\n    }\n    switch (a) {\n        case 1:\n            break;\n        default:\n            foo(function () {\n                bar();\n            });\n    }\n    return /ab[c"]+/g.test('a') ? 1 : 2;\n}\n`],
  typescript: [file('vscode/client/src/extension.ts'), `export class Point<T extends object> {\n\tprivate x = 0;\n\n\tconstructor(readonly name: string, y?: number) {\n\t\tsuper();\n\t\tthis.move({ x: 1, y: 2 }, (a) => a.x);\n\t}\n\n\t/** Moves. */\n\tasync move(p: { x: number; y: number }, fn?: (a: Point<T>) => void): Promise<void> {\n\t\tfor (const k of [1, 2, 3])\n\t\t\tawait fn?.(this);\n\t}\n}\n`],
  python: [file('scripts/gdb-omg.py'), `import os\n\nclass Thing(Base):\n    """A thing."""\n\n    def __init__(self, name, *args):\n        self.name = name  # its name\n        if name:\n            for x in args:\n                print(f"{x!r}: {name}")\n            else:\n                pass\n        elif not args:\n            return\n\n    def add(self, a, b=(1, 2)):\n        try:\n            return a + b[0]\n        except (ValueError, KeyError) as e:\n            raise\n`],
  html: [`<!DOCTYPE html>\n<html>\n<head>\n  <title>A page</title>\n  <style>\n    body {\n      color: red; /* not blue */\n    }\n  </style>\n  <script>\n    function go(a) {\n      // say it\n      if (a) { alert("hello"); }\n    }\n  </script>\n</head>\n<body class="main">\n  <!-- a comment -->\n  <div id="x">\n    <p>Some <b>text</b></p>\n    <ul>\n      <li>one</li>\n      <li>two</li>\n    </ul>\n  </div>\n</body>\n</html>\n`],
  css: [`@import url("a.css");\n\n/* head */\n.head, a:hover > b {\n  color: #fff;\n  background: url('x.png') no-repeat;\n}\n\n@media (max-width: 100px) {\n  .head {\n    margin: 0 auto;\n  }\n}\n`],
  json: [`{\n  "name": "thing",\n  "list": [1, 2, [3, 4], { "a": null }],\n  "deep": {\n    "x": true,\n    "text": "say \\"hi\\""\n  }\n}\n`],
  c: [file('src/runtime/omg_rt.h'), `#include <stdio.h>\n#define MAX(a, b) ((a) > (b) ? (a) : (b))\n\n/*\n * Says hello.\n */\nint main(int argc, char **argv)\n{\n\tint i = 0;\n\tchar c = 'x';\n\tif (argc > 1) {\n\t\tprintf("%s\\n", argv[1]); // one\n\t} else\n\t\treturn -1;\n\tfor (i = 0; i < 3; i++) {\n\t\tputs("x");\n\t}\n\treturn 0;\n}\n`],
  go: [`package main\n\nimport (\n\t"fmt"\n\t"os"\n)\n\n// Run runs.\nfunc Run(args []string) (err error) {\n\tfor i, a := range args {\n\t\tswitch a {\n\t\tcase "x":\n\t\t\tfmt.Println(i, \`raw\`)\n\t\tdefault:\n\t\t\tgo func() {\n\t\t\t\tos.Exit(1)\n\t\t\t}()\n\t\t}\n\t}\n\treturn nil\n}\n`],
  rust: [file('rust/src/ast.rs'), `/// A point.\n#[derive(Debug)]\npub struct Point<'a, T> {\n    x: T,\n    name: &'a str,\n}\n\nimpl<'a, T> Point<'a, T> {\n    pub fn new(x: T) -> Self {\n        let v = vec![1, 2, 3];\n        match v.len() {\n            0 => 'x',\n            n if n > 2 => { println!("{}", n); }\n            _ => (),\n        }\n    }\n}\n`],
  ruby: [`require 'set'\n\nclass Dog < Animal\n  attr_reader :name\n\n  def initialize(name)\n    @name = name # its name\n    if name.empty?\n      raise ArgumentError, "no #{name}"\n    elsif name == 'x'\n      puts "x"\n    else\n      [1, 2].each do |i|\n        puts i\n      end\n    end\n  end\nend\n`],
  php: [`<html>\n<?php\nnamespace App;\n\n/**\n * A user.\n */\nclass User extends Base\n{\n    private $name = 'x';\n\n    public function name(array $a = []): string\n    {\n        if ($a) {\n            foreach ($a as $k => $v) {\n                echo "$k: {$v}"; # say\n            }\n        }\n        return $this->name;\n    }\n}\n?>\n<p>text</p>\n`],
  lua: [`local M = {}\n\n-- adds\nfunction M.add(a, b)\n  if a > b then\n    return a\n  elseif a == b then\n    for i = 1, 3 do\n      print("x" .. i, 'y')\n    end\n  end\n  local t = { 1, 2, x = [[long]] }\n  return a + b\nend\n\nreturn M\n`],
  shellscript: [file('scripts/build.sh'), `#!/bin/bash\n# does it\nset -e\nfor f in *.txt; do\n  if [ -f "$f" ]; then\n    echo "$(basename "$f")" | sed 's/a/b/'\n  else\n    case $f in\n      a) echo \${f%.*} ;;\n    esac\n  fi\ndone\n`],
  markdown: [file('docs/README.md'), `# Title\n\nSome *text* with \`code\` and a [link](http://x.y).\n\n- one\n- two\n  - three\n\n1. first\n2. second\n\n\`\`\`js\nlet a = "b";\n\`\`\`\n\n| a | b |\n| - | - |\n`],
  yaml: [`# config\nname: thing\nlist:\n  - a: 1\n    b: "two"\n  - [x, y]\nmap:\n  key: { a: 1 }\n  text: |\n    some\n    lines\n`],
  java: [`package a.b;\n\nimport java.util.List;\n\n/**\n * A thing.\n */\npublic class Thing<T> extends Base {\n    @Override\n    public String toString() {\n        if (list.isEmpty()) {\n            return "none";\n        } else if (x == 'c') {\n            for (int i = 0; i < 3; i++)\n                call(i);\n        }\n        List<String> l = new ArrayList<>();\n        l.forEach(a -> {\n            System.out.println(a);\n        });\n        return super.toString();\n    }\n}\n`],
  plaintext: [`One line of text, (with brackets) and "quotes".\n\tA tab first, then more\n\nthe third paragraph\n    is further in\nlast_line kebab-case camelCase HTTPServer\n`],
};
const only = process.argv[5] ? process.argv[5].split(',') : Object.keys(texts);

const wild = ['😀', '日本語', 'é', 'e\u0301', '👩‍👩‍👧', 'Ünïcödé', '„“', '\u00a0', '👍🏽', '𝒳', '한글'];
function text(lang) {
  const all = of(texts[lang]).split('\n'), n = 1 + int(maybe(0.2) ? 22 : 9), from = int(Math.max(1, all.length - n)), lines = all.slice(from, from + n).map((l) => l.length > 90 ? l.slice(0, 90) : l);
  const base = Math.min(...lines.filter((l) => l.trim()).map((l) => l.match(/^\s*/)[0].length), 99);
  let out = lines.map((l) => l.slice(maybe(0.7) ? base : 0));
  if (maybe(0.2)) out = out.map((l) => l.replace(/^( {2}|\t)+/, (s) => '\t'.repeat(Math.ceil(s.replace(/\t/g, '    ').length / 4))));
  for (let i = 0; i < out.length; i++) {
    if (maybe(0.05)) out[i] = '';
    if (maybe(0.05)) out[i] += of([' ', '  ', '\t', ' \t ']);
    if (maybe(0.04)) out[i] = of(['    ', '\t', '  ', ' \t']);
    if (maybe(0.05) && wildly) { const at = int(out[i].length + 1); out[i] = out[i].slice(0, at) + of(wild) + out[i].slice(at); }
    if (maybe(0.04)) out[i] = ' ' + out[i];
  }
  return out;
}
let wildly = true;
const fair = (l, c) => { while (c > 0 && c < l.length && (l.charCodeAt(c) & 0xfc00) === 0xdc00) c--; return c; };
function place(lines) {
  const i = int(lines.length), l = lines[i], r = rnd();
  let c;
  if (r < 0.2) c = 0; else if (r < 0.4) c = l.length; else if (r < 0.55) c = l.match(/^\s*/)[0].length;
  else if (r < 0.75) { const at = [...l.matchAll(/[(){}\[\]"'`<>]/g)].map((m) => m.index + int(2)); c = at.length ? of(at) : int(l.length + 1); } else c = int(l.length + 1);
  return [i, fair(l, Math.min(c, l.length))];
}
function carets(lines, how = {}) {
  const n = how.one || maybe(0.55) ? 1 : 2 + int(3), out = [];
  for (let i = 0; i < n; i++) {
    const a = place(lines);
    if (maybe(how.empty ?? 0.65)) out.push([...a, ...a]);
    else if (maybe(0.5)) { const l = lines[a[0]], c = fair(l, int(l.length + 1)); out.push([...a, a[0], c]); } else out.push([...a, ...place(lines)]);
  }
  return out;
}
const move = ['cursorLeft', 'cursorRight', 'cursorUp', 'cursorDown', 'cursorHome', 'cursorEnd', 'cursorLineStart', 'cursorLineEnd', 'cursorTop', 'cursorBottom', 'cursorWordLeft', 'cursorWordRight', 'cursorWordStartLeft', 'cursorWordEndLeft', 'cursorWordStartRight',
  'cursorWordEndRight', 'cursorWordPartLeft', 'cursorWordPartRight', 'cursorWordAccessibilityLeft', 'cursorWordAccessibilityRight'];
const keys = ['(', '[', '{', '"', "'", '`', ')', ']', '}', 'a', 'b', ' ', '\n', '\n', ';', ',', '.', '*', '/', '-', '<', '>', ':', 'x', '1', '#', 'é', '😀', 'e', 'n', 'd'];
const words = ['{', '}', 'end', 'else', '/**', '/*', '//', 'if (a) {', '<div>', '</div>', '"""', "''", '();', 'return x;', '[1, 2]', ' * ', 'fi', '- a', 'elif x:', "f'", '`${', '<!--'];
const type = (s) => [...s].map((c) => ['type', { text: c }]);
const pasted = ['x', 'two words', 'one\n', 'one\ntwo', 'one\ntwo\n', '    in();\n    out();\n', 'a\r\nb\r\n', '\tx\n\t\ty\n', '{\n  a\n}', '😀\n日本', 'a\nb\nc', '\n', '  '];
const line = (id) => 'editor.action.' + id;
const kinds = {
  move: (l) => [carets(l), Array.from({ length: 2 + int(5) }, () => maybe(0.12) ? of([['cursorPageDown', { pageSize: 1 + int(4) }], ['cursorPageUp', { pageSize: 1 + int(4) }], ['cursorPageDownSelect', { pageSize: 2 }]]) : [of(move) + (maybe(0.35) ? 'Select' : '')])],
  more: (l) => [carets(l), Array.from({ length: 1 + int(4) }, () => maybe(0.3) ? [of(move) + (maybe(0.3) ? 'Select' : '')] : maybe(0.35) ? ['cursorMove', { to: of(['left', 'right', 'up', 'down', 'wrappedLineStart', 'wrappedLineEnd', 'wrappedLineColumnCenter', 'wrappedLineFirstNonWhitespaceCharacter',
    'wrappedLineLastNonWhitespaceCharacter', 'nextBlankLine', 'prevBlankLine']), by: of(['line', 'character', 'halfLine', 'wrappedLine', undefined]), value: of([1, 1, 2, 3, undefined]), select: maybe(0.3) }]
    : [of(['cursorColumnSelectLeft', 'cursorColumnSelectRight', 'cursorColumnSelectDown', 'cursorColumnSelectUp', 'cursorColumnSelectRight', 'cursorColumnSelectDown', 'expandLineSelection', 'cancelSelection', 'removeSecondaryCursors', 'editor.action.selectAll', 'editor.action.insertCursorAbove',
      'editor.action.insertCursorBelow', 'editor.action.insertCursorAtEndOfEachLineSelected', 'editor.action.addCursorsToBottom', 'editor.action.addCursorsToTop', 'cursorEnd', 'cursorEndSelect', 'cursorUndo', 'cursorUndo', 'cursorRedo'])])],
  type: (l) => [carets(l, { empty: 0.8 }), Array.from({ length: 1 + int(4) }, () => maybe(0.25) ? type(of(words)) : maybe(0.75) ? type(of(keys)) : [[of(['deleteLeft', 'deleteLeft', 'deleteRight', 'tab', 'outdent', 'undo', 'cursorLeft', 'cursorRight', 'cursorDown'])]]).flat()],
  erase: (l) => [carets(l), Array.from({ length: 1 + int(3) }, () => [of(['deleteLeft', 'deleteRight', 'deleteWordLeft', 'deleteWordRight', 'deleteWordStartLeft', 'deleteWordEndLeft', 'deleteWordStartRight', 'deleteWordEndRight', 'deleteWordPartLeft', 'deleteWordPartRight', 'deleteInsideWord', 'deleteAllLeft',
    'deleteAllRight'])])],
  lines: (l) => [carets(l, { empty: 0.5 }), Array.from({ length: 1 + int(2) }, () => [line(of(['copyLinesUpAction', 'copyLinesDownAction', 'duplicateSelection', 'moveLinesUpAction', 'moveLinesDownAction', 'moveLinesUpAction', 'moveLinesDownAction', 'deleteLines', 'joinLines', 'insertLineAfter', 'insertLineBefore',
    'indentLines', 'outdentLines', 'sortLinesAscending', 'sortLinesDescending', 'reverseLines', 'removeDuplicateLines', 'trimTrailingWhitespace', 'moveCarretLeftAction', 'moveCarretRightAction', 'insertFinalNewLine']))])],
  letters: (l) => { return [carets(l, { empty: 0.4 }), [[line(of(['transformToUppercase', 'transformToLowercase', 'transformToTitlecase', 'transformToSnakecase', 'transformToCamelcase', 'transformToPascalcase', 'transformToKebabcase', 'transpose', 'transposeLetters']))]]]; },
  comment: (l) => [carets(l, { empty: 0.4 }), Array.from({ length: 1 + int(2) }, () => [line(of(['commentLine', 'commentLine', 'blockComment', 'blockComment', 'addCommentLine', 'removeCommentLine']))])],
  indent: (l) => [carets(l, { empty: 0.5 }), Array.from({ length: 1 + int(3) }, () => maybe(0.3) ? ['type', { text: '\n' }] : [of(['tab', 'tab', 'outdent', 'lineBreakInsert', line('insertLineAfter'), line('insertLineBefore'), line('indentLines'), line('outdentLines'), line('reindentlines'), line('reindentselectedlines'),
    line('indentationToSpaces'), line('indentationToTabs')])])],
  paste: (l) => [carets(l, { empty: 0.6 }), maybe(0.5) ? [['paste', { text: of(pasted), pasteOnNewLine: maybe(0.3), multicursorText: null, mode: null }]] : [['copy'], [of(['cursorDown', 'cursorEnd', 'cursorRight', 'cursorDown'])], ['paste back', { line: maybe(0.4) }], [of(['cut', 'cursorUp', 'undo'])]]],
  brackets: (l) => [carets(l), Array.from({ length: 1 + int(2) }, () => of([[line('jumpToBracket')], [line('selectToBracket'), { selectBrackets: maybe(0.5) }], [line('jumpToBracket')], [line('removeBrackets')]]))],
  smart: (l) => [carets(l, { empty: 0.8 }), Array.from({ length: 2 + int(5) }, () => [line('smartSelect.' + of(['expand', 'expand', 'expand', 'shrink']))])],
  over: (l) => [carets(l, { empty: 0.8 }), [['editor.action.toggleOvertypeInsertMode'], ...Array.from({ length: 1 + int(3) }, () => maybe(0.2) ? type(of(words)) : [maybe(0.7) ? ['type', { text: of(keys) }] : of([['cursorRight'], ['deleteLeft'], ['undo'], ['tab'], ['paste', { text: of(pasted), pasteOnNewLine: false, multicursorText: null, mode: null }]])]).flat(), ['editor.action.toggleOvertypeInsertMode']]],
  broken: (l) => [carets(l), Array.from({ length: 2 + int(5) }, () => maybe(0.2) ? ['cursorMove', { to: of(['up', 'down', 'wrappedLineStart', 'wrappedLineEnd', 'wrappedLineColumnCenter', 'wrappedLineFirstNonWhitespaceCharacter', 'wrappedLineLastNonWhitespaceCharacter']), by: of(['line', 'wrappedLine', undefined]), value: 1 + int(3), select: maybe(0.3) }]
    : [maybe(0.1) ? of(['deleteAllLeft', 'deleteAllRight', 'editor.action.insertCursorBelow', 'editor.action.insertCursorAbove']) : of(['cursorUp', 'cursorDown', 'cursorDown', 'cursorUp', 'cursorHome', 'cursorEnd', 'cursorLeft', 'cursorRight', 'cursorLineStart', 'cursorLineEnd']) + (maybe(0.3) ? 'Select' : '')])],
  like: (l) => [carets(l, { empty: 0.6 }), Array.from({ length: 1 + int(4) }, () => [line(of(['addSelectionToNextFindMatch', 'addSelectionToNextFindMatch', 'addSelectionToPreviousFindMatch', 'moveSelectionToNextFindMatch', 'moveSelectionToPreviousFindMatch', 'selectHighlights']))])],
};
const choices = { autoIndent: ['none', 'keep', 'brackets', 'advanced'], autoClosingBrackets: ['always', 'beforeWhitespace', 'never'], autoClosingQuotes: ['always', 'beforeWhitespace', 'never'], autoClosingDelete: ['always', 'never'], autoClosingOvertype: ['always', 'never'],
  autoSurround: ['never', 'quotes', 'brackets'], useTabStops: [false], stickyTabStops: [true], emptySelectionClipboard: [false], multiCursorPaste: ['full'], trimWhitespaceOnDelete: [true], wordSeparators: ['./\\()"\'-:,;<>~!@#$%^&*|+=[]{}`~?'],
  comments: [{ insertSpace: false, ignoreEmptyLines: true }, { insertSpace: true, ignoreEmptyLines: false }] };
const wanted = process.argv[4] === 'all' || !process.argv[4] ? Object.keys(kinds) : process.argv[4].split(','), count = +process.argv[3] || 100, groups = [];
const at_once = 25;
for (let done = 0; done < count; done += at_once) {
  const options = {};
  if (maybe(0.5)) for (const k of Object.keys(choices)) if (maybe(0.15)) options[k] = of(choices[k]);
  const breaks = wanted.includes('broken') && maybe(wanted.length === 1 ? 1 : 0.12);          // lines broken at a column, in groups of their own
  if (breaks) Object.assign(options, { wordWrap: 'wordWrapColumn', wordWrapColumn: 12 + int(20), wrappingIndent: of(['same', 'none', 'indent', 'deepIndent']) });
  const size = of([4, 4, 2, 8, 3]), g = { lang: of(only), options, model: { tabSize: size, indentSize: maybe(0.85) ? size : of([2, 4]), insertSpaces: maybe(0.7) }, cases: [] };
  for (let i = 0; i < at_once; i++) {
    let kind = breaks ? 'broken' : of(wanted.filter((k) => k !== 'broken'));
    if (kind === 'smart' && !['python', 'c', 'go', 'rust', 'ruby', 'lua', 'shellscript', 'java', 'plaintext', 'yaml'].includes(g.lang)) kind = 'brackets';       // others have a language server that is asked first
    wildly = kind !== 'broken' && (kind !== 'letters' || maybe(0.2));        // how wide a letter is that no font has is not ours to compare
    const lines = text(g.lang), [sels, steps] = kinds[kind](lines), ends = maybe(0.1) && !steps.some((t) => /transpose/.test(t[0])) ? '\r\n' : '\n';
    if (maybe(0.35) && !['move', 'smart', 'like', 'more', 'broken'].includes(kind)) { steps.push(['undo']); if (maybe(0.5)) steps.push(['undo']); if (maybe(0.4)) steps.push(['redo']); if (maybe(0.3)) steps.push(['type', { text: 'z' }]); }
    g.cases.push([lines.join(ends), sels, steps]);
  }
  groups.push(g);
}
groups.sort((a, b) => only.indexOf(a.lang) - only.indexOf(b.lang));
console.log(JSON.stringify(groups));
