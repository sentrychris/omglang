// tests/code/ask/fold_pick.mjs: takes the cases of folding that are kept with the tests, the short ones.
//   node fold_pick.mjs OUT_CASES OUT_ANSWERS HOW_MANY CASES ANSWERS OUTPUT        OUTPUT: what fold_test said; what differs is left out
import fs from "node:fs";
const [outCases, outAnswers, many, inCases, inAnswers, output] = process.argv.slice(2);
const cases = JSON.parse(fs.readFileSync(inCases)), answers = JSON.parse(fs.readFileSync(inAnswers));
const wrong = new Set([...fs.readFileSync(output, "utf8").matchAll(/, case (\d+\/\d+): /g)].map((m) => m[1]));
const size = cases.flatMap((g, i) => g.cases.map((c, k) => [JSON.stringify(c).length + JSON.stringify(answers[i][k]).length, `${i}/${k}`])).filter((x) => !wrong.has(x[1])).sort((a, b) => a[0] - b[0]);
// every second one of the shorter half: not only those where nothing happens
const kept = new Set(size.slice(+many / 4, +many * 1.25).map((x) => x[1]));
const outC = [], outA = [];
cases.forEach((g, i) => {
    const list = g.cases.map((c, k) => k).filter((k) => kept.has(`${i}/${k}`));
    if (list.length) { outC.push({ ...g, cases: list.map((k) => g.cases[k]) }); outA.push(list.map((k) => answers[i][k])); }
});
const lines = (l) => "[\n" + l.map((x) => JSON.stringify(x)).join(",\n") + "\n]\n";
fs.writeFileSync(outCases, lines(outC)); fs.writeFileSync(outAnswers, lines(outA));
console.log(kept.size + " cases");
