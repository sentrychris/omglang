// tests/code/ask/edit_pick.mjs: takes the cases that are kept with the tests out of many: some with every command, short ones first.
//
//   node edit_pick.mjs OUT_CASES OUT_ANSWERS HOW_OFTEN CASES ANSWERS OUTPUT [CASES ANSWERS OUTPUT ...]
//
// OUTPUT is what edit_test said about these cases: what differs is left out, README.md says why it does.
import fs from "node:fs";

const [outCases, outAnswers, often, ...files] = process.argv.slice(2);
const groups = [];
for (let f = 0; f < files.length; f += 3) {
    const cases = JSON.parse(fs.readFileSync(files[f])), answers = JSON.parse(fs.readFileSync(files[f + 1]));
    const wrong = new Set([...fs.readFileSync(files[f + 2], "utf8").matchAll(/, case (\d+\/\d+): /g)].map(m => m[1]));
    cases.forEach((g, i) => groups.push({ g, list: g.cases.map((c, k) => ({ c, a: answers[i][k], bad: wrong.has(`${i}/${k}`) })).filter(x => !x.bad) }));
}
// what a step was made of is written once for the steps that have the same
function short(answer) {
    let last = null;
    return answer.map((step, i) => {
        if (i === 0 || typeof step === "string") return step;
        const now = JSON.stringify(step[2]);
        const out = now === last && step[2] !== 0 ? [step[0], step[1], 1, ...step.slice(3)] : step;
        last = now;
        return out;
    });
}
const all = [];
for (const x of groups) for (const one of x.list) { one.x = x; one.short = short(one.a); one.size = JSON.stringify(one.c).length + JSON.stringify(one.short).length; all.push(one); }
all.sort((p, q) => p.size - q.size);
const count = {};
const taken = new Map();
for (const one of all) {
    // each command, and each command in each language
    const keys = one.c[2].flatMap(step => [[step[0], +often], [step[0] + " " + one.x.g.lang, 1]]);
    if (!keys.some(([k, n]) => (count[k] ?? 0) < n)) continue;
    for (const [k] of keys) count[k] = (count[k] ?? 0) + 1;
    if (!taken.has(one.x)) taken.set(one.x, []);
    taken.get(one.x).push(one);
}
const cases = [], answers = [];
for (const [x, list] of taken) { cases.push({ ...x.g, cases: list.map(o => o.c) }); answers.push(list.map(o => o.short)); }
fs.writeFileSync(outCases, "[\n" + cases.map(g => JSON.stringify(g)).join(",\n") + "\n]\n");
fs.writeFileSync(outAnswers, "[\n" + answers.map(g => JSON.stringify(g)).join(",\n") + "\n]\n");
console.log([...taken.values()].reduce((n, l) => n + l.length, 0) + " cases of " + all.length + ", " + Object.keys(count).filter(k => !k.includes(" ")).length + " commands");
