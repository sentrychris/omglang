// Runs cases inside the real VS Code: see edit_cases.mjs, which makes them. For the tool that runs a script inside its window, see README.md here.
// arg: [{lang, options, model: {tabSize, indentSize, insertSpaces}, cases: [[text, [[anchor line, column, caret line, column], ...], [[command, args], ...]], ...]}, ...],
// lines and columns from 0, columns in UTF-16. Answers: for each case the selections at the beginning, then for each step [selections, text or 0 when it is the same,
// what the lines are made of before the step where that is not plain code, the kinds for a sign that is typed, what was copied],
// or a text when VS Code failed at this step: the case ends there.
async (vs, groups) => {
  const e = vs.ed, m = e.getModel(), out = [];
  const T = m.tokenization, wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const usual = { autoIndent: 'full', autoClosingBrackets: 'languageDefined', autoClosingQuotes: 'languageDefined', autoClosingComments: 'languageDefined', autoClosingDelete: 'auto', autoClosingOvertype: 'auto',
    autoSurround: 'languageDefined', useTabStops: true, stickyTabStops: false, emptySelectionClipboard: true, multiCursorPaste: 'spread', trimWhitespaceOnDelete: false, columnSelection: false, wordWrap: 'off', wordWrapColumn: 80, wrappingIndent: 'same',
    wordSeparators: '`~!@#$%^&*()-=+[{]}\\|;:\'",.<>/?', comments: { insertSpace: true, ignoreEmptyLines: true }, quickSuggestions: false, suggestOnTriggerCharacters: false, parameterHints: { enabled: false },
    formatOnType: false, formatOnPaste: false, linkedEditing: false, autoIndentOnPaste: false, autoIndentOnPasteWithinString: true, matchBrackets: 'never', selectionHighlight: false, occurrencesHighlight: 'off',
    smartSelect: { selectLeadingAndTrailingWhitespace: true, selectSubwords: true }, selectedTextMatchMode: 'findOptions', multiCursorMergeOverlapping: true, dropIntoEditor: { enabled: false }, pasteAs: { enabled: false } };
  const sels = () => e.getSelections().map((s) => [s.selectionStartLineNumber - 1, s.selectionStartColumn - 1, s.positionLineNumber - 1, s.positionColumn - 1]);
  const pieces = () => {
    let any = false; const all = {}, main = m.getLanguageId();
    T.forceTokenization(m.getLineCount());
    for (let l = 1; l <= m.getLineCount(); l++) {
      const t = T.getLineTokens(l), list = [];
      for (let i = 0; i < t.getCount(); i++) {
        const std = t.getStandardTokenType(i), kind = std === 0 ? ((t.getMetadata(i) & 1024) ? 0 : 4) : std, lang = t.getLanguageId(i), last = list[list.length - 1];
        if (last && last[1] === kind && last[2] === (lang === main ? 0 : lang)) last[0] = t.getEndOffset(i); else list.push([t.getEndOffset(i), kind, lang === main ? 0 : lang]);
      }
      // whether a string goes on from the line above: only the tokenizer knows
      if ((list[0][1] === 2 || !m.getLineContent(l)) && !/^\s/.test(m.getLineContent(l)) && T.tokenizeLinesAt(l, [' ' + m.getLineContent(l)])?.[0]?.getStandardTokenType(0) === 2) { all['s' + (l - 1)] = 1; any = true; }
      if (list.length !== 1 || list[0][1] !== 0 || list[0][2] !== 0) { all[l - 1] = list; any = true; }
    }
    return any ? all : 0;
  };
  const vm = e._getViewModel();
  let copied = null, over = false;
  const seen = {};
  e.focus();
  for (const g of groups) {
    if (m.getLanguageId() !== g.lang) { m.setLanguage(g.lang); m.setValue('a'); await wait(seen[g.lang] ? 60 : 1500); seen[g.lang] = 1; }
    // VS Code only looks at stickyTabStops again when a setting like useTabStops has changed too
    const o = { ...usual, ...g.options };
    e.updateOptions({ ...o, useTabStops: !o.useTabStops }); e.updateOptions(o);
    const list = []; let n = 0;
    for (const [text, first, steps] of g.cases) {
      m.updateOptions({ trimAutoWhitespace: true, ...g.model }); e.setPosition({ lineNumber: 1, column: 1 }); m.setValue(text);
      e.setSelections(first.map(([a, b, c, d]) => ({ selectionStartLineNumber: a + 1, selectionStartColumn: b + 1, positionLineNumber: c + 1, positionColumn: d + 1 })));
      const one = [sels()]; let was = m.getValue();
      for (const [command, args] of steps) {
        const before = pieces(), kinds = command === 'type' && args.text.length < 3 ? e.getSelections().map((s) => T.getTokenTypeIfInsertingCharacter(s.positionLineNumber, s.positionColumn, '0')) : 0;
        let extra = 0;
        try {
        // steps that changed nothing are passed over: ours are not kept for Undo
        if (command === 'undo' || command === 'redo') { const v = m.getValue(); do m[command](); while (m.getValue() === v && m[command === 'undo' ? 'canUndo' : 'canRedo']()); }
        else if (command === 'copy') { const c = vm.getPlainTextToCopy(e.getSelections(), g.options.emptySelectionClipboard ?? true, false); copied = c.sourceText ?? c; extra = copied; }
        else if (command === 'paste back') { if (copied && copied.length) e.trigger('keyboard', 'paste', { text: Array.isArray(copied) ? copied.join(m.getEOL()) : copied, pasteOnNewLine: args.line, multicursorText: Array.isArray(copied) ? copied : null, mode: null }); }
        else { if (/Overtype/.test(command)) over = !over; const a = e.getAction(command); if (a) await a.run(args ?? undefined); else e.trigger('keyboard', command, args ?? undefined); }
        } catch (x) { one.push(String(x.message ?? x)); break; }
        const now = m.getValue();
        one.push([sels(), now === was ? 0 : now, before, kinds && kinds.some((k) => k) ? kinds : 0, extra]); was = now;
      }
      if (over) { over = false; await e.getAction('editor.action.toggleOvertypeInsertMode').run(); }
      list.push(one);
      if (++n % 200 === 0) await wait(0);
    }
    out.push(list);
  }
  e.updateOptions(usual); m.setValue('a');
  return out;
}
