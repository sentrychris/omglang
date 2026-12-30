// What VS Code's find widget does: see find_cases.mjs, which makes the cases, and README.md.
// arg: [{lang, options, cases: [[text, selections, [[command, args], ...]], ...]}, ...]; commands of the editor and: "find text" and "replace text" (what is typed into the
// fields), "select" (selections). Answers: for each case after each step [selections, text or 0 when it is the same, [shown, replace shown, text, replacement,
// flags (1 regex, 2 word, 4 case, 8 preserve), where to look or 0, position, count, 1 when the find field has the keyboard, 2 the other one, 0 none of them]]
async (vs, groups) => {
  const e = vs.ed, m = e.getModel(), out = [], wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const c = e.getContribution('editor.contrib.findController'), s = c.getState();
  const usual = { cursorMoveOnType: true, findOnType: true, seedSearchStringFromSelection: 'always', autoFindInSelection: 'never', addExtraSpaceOnTop: true, loop: true, closeOnResult: false, history: 'never', replaceHistory: 'never' };
  const sel = (r) => [r.startLineNumber - 1, r.startColumn - 1, r.endLineNumber - 1, r.endColumn - 1];
  const sels = () => e.getSelections().map((r) => [r.selectionStartLineNumber - 1, r.selectionStartColumn - 1, r.positionLineNumber - 1, r.positionColumn - 1]);
  const set = (list) => e.setSelections(list.map(([a, b, x, y]) => ({ selectionStartLineNumber: a + 1, selectionStartColumn: b + 1, positionLineNumber: x + 1, positionColumn: y + 1 })), 'keyboard', 3);
  const settle = () => { const w = c._model; if (w && w._updateDecorationsScheduler.isScheduled()) { w._updateDecorationsScheduler.cancel(); w.research(false); } };
  const where = () => { const a = document.activeElement, w = a && a.closest('.find-widget'); return !w ? 0 : a.closest('.replace-part') ? 2 : a.closest('.find-part') && a.tagName === 'TEXTAREA' ? 1 : 3; };
  const state = () => [s.isRevealed ? 1 : 0, s.isReplaceRevealed ? 1 : 0, s.searchString, s.replaceString, (s.isRegex ? 1 : 0) + (s.wholeWord ? 2 : 0) + (s.matchCase ? 4 : 0) + (s.preserveCase ? 8 : 0), s.searchScope ? s.searchScope.map(sel) : 0, s.matchesPosition, s.matchesCount, where()];
  e.updateOptions({ wordWrap: 'off', autoClosingBrackets: 'never', autoClosingQuotes: 'never', autoIndent: 'none', quickSuggestions: false, wordSeparators: '`~!@#$%^&*()-=+[{]}\\|;:\'",.<>/?' });
  m.setValue('a'); m.setLanguage('plaintext'); await wait(300);
  for (const g of groups) {
    e.updateOptions({ find: { ...usual, ...g.options } });
    const list = [];
    for (const [text, first, steps] of g.cases) {
      e.focus(); await wait(0);
      s.change({ searchString: '', replaceString: '', isRegex: false, wholeWord: false, matchCase: false, preserveCase: false, searchScope: null, isRevealed: false, isReplaceRevealed: false }, false);
      s.changeMatchInfo(0, 0, undefined);
      m.setValue(text); set(first);
      const one = []; let was = m.getValue();
      for (const [command, args] of steps) {
        try {
          if (command === 'select') set(args);
          else if (command === 'find text') { if (s.isRevealed) s.change({ searchString: args }, true); }
          else if (command === 'replace text') { if (s.isRevealed) s.change({ replaceString: args }, false); }
          else if (command === 'undo') m.undo();
          else if (command === 'editor') { e.focus(); await wait(0); }
          else {
            const a = e.getAction(command);
            if (a) await a.run(args ?? undefined); else e.trigger('keyboard', command, args ?? undefined);
            await wait(0);
          }
        } catch (x) { one.push(String(x.message ?? x)); break; }
        settle();
        const now = m.getValue();
        one.push([sels(), now === was ? 0 : now, state()]); was = now;
      }
      list.push(one);
    }
    out.push(list);
  }
  s.change({ isRevealed: false }, false);
  return out;
}
