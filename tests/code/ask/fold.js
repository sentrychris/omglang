// What VS Code folds: see fold_cases.mjs, which makes the cases, and README.md.
// arg: [{lang, given, options, model, cases: [[text, selections, [[command, args], ...], what a provider says: [[first line, last line, kind], ...] or 0], ...]}, ...]
// Answers: for each case, at the beginning and after each step, [selections, [[first line, last line, 1 when closed, 0 found | 1 made by hand | 2 kept, kind], ...]]
async (vs, groups) => {
  const e = vs.ed, m = e.getModel(), out = [], wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const c = e.getContribution('editor.contrib.folding');
  let ranges = [];
  const sels = () => e.getSelections().map((s) => [s.selectionStartLineNumber - 1, s.selectionStartColumn - 1, s.positionLineNumber - 1, s.positionColumn - 1]);
  const now = async () => {
    for (let i = 0; i < 2; i++) { c.updateScheduler.defaultDelay = 0; c.triggerFoldingModelChanged(); await c.getFoldingModel(); }
    const r = c.foldingModel.regions, list = [];
    for (let i = 0; i < r.length; i++) { const f = r.toFoldRange(i); list.push([f.startLineNumber - 1, f.endLineNumber - 1, f.isCollapsed ? 1 : 0, f.source, f.type ?? '']); }
    return [sels(), list];
  };
  e.updateOptions({ wordWrap: 'off', autoIndent: 'none', autoClosingBrackets: 'never', autoClosingQuotes: 'never', formatOnType: false, quickSuggestions: false, suggestOnTriggerCharacters: false, folding: true });
  e.focus();
  for (const g of groups) {
    if (m.getLanguageId() !== g.lang) { m.setValue('a'); m.setLanguage(g.lang); await wait(800); }
    e.updateOptions({ ...g.options, foldingStrategy: g.given ? 'auto' : 'indentation' });
    const mine = { provideFoldingRanges: () => ranges }, stop = g.given ? c.languageFeaturesService.foldingRangeProvider.register('*', mine) : null;
    // only this one
    c.constructor.setFoldingRangeProviderSelector?.((list) => g.given ? list.filter((p) => p === mine) : list);
    c.onFoldingStrategyChanged();
    const list = [];
    for (const [text, first, steps, given] of g.cases) {
      m.updateOptions({ trimAutoWhitespace: true, indentSize: g.model.tabSize, ...g.model });
      ranges = [];
      m.setValue(''); c.onModelChanged(); m.setValue(text);
      ranges = (given || []).map(([a, b, k]) => ({ start: a + 1, end: b + 1, kind: k ? { value: k } : undefined }));
      e.setSelections(first.map(([a, b, x, y]) => ({ selectionStartLineNumber: a + 1, selectionStartColumn: b + 1, positionLineNumber: x + 1, positionColumn: y + 1 })));
      const one = [await now()];
      for (const [command, args] of steps) {
        try {
          if (command === 'select') e.setSelections(args.filter((s) => s[0] < m.getLineCount() && s[2] < m.getLineCount()).map(([a, b, x, y]) => ({ selectionStartLineNumber: a + 1, selectionStartColumn: b + 1, positionLineNumber: x + 1, positionColumn: y + 1 })));
          else if (command === 'undo') m.undo();
          else { const a = e.getAction(command); if (a) await a.run(args ?? undefined); else e.trigger('keyboard', command, args ?? undefined); }
        } catch (x) { one.push(String(x.message ?? x)); break; }
        // a caret in what is folded opens it, after a while
        c.cursorChangedScheduler?.cancel(); c.revealCursor(); await wait(0);
        one.push(await now());
      }
      list.push(one);
    }
    stop?.dispose();
    out.push(list);
  }
  return out;
}
