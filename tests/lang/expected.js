// tests/lang/expected.js
//
// What another implementation of Unicode's CLDR, the one inside of node,
// says about our languages. lang_test.omg compares tools/lang/say.omg
// with it, line by line:
//
//     node tests/lang/expected.js > tests/lang/expected.txt
//
// forms    the form for each number: its place among the forms of a .po file
// number   numbers with separators
// percent  0 to 100, with the sign on its side
// dates    three days in every way that we write them; and the time
// order    words from our own translations, as a dictionary has them

const fs = require('fs');
const path = require('path');

const LANGUAGES = ['ar', 'de', 'es', 'fr', 'he', 'hi', 'it', 'ja', 'ko', 'nl', 'pl', 'pt', 'ru', 'tr', 'uk', 'vi', 'zh', 'zh-Hant'];
const MORE = [1000, 1001, 1002, 1005, 1011, 1021, 1111, 10000, 12345, 1000000, 1000001, 2000000];
const NUMBERS = ['0', '7', '999', '1000', '9999', '12345', '123456', '1234567', '-1234567', '0.5', '1234.25'];
const DAYS = [Date.UTC(2026, 11, 25, 15, 4, 5), Date.UTC(2024, 1, 29, 0, 0, 0), Date.UTC(1999, 7, 1, 9, 30, 59)];

// Arabic is spoken in many countries; ours writes 1, 2, 3.
const locale = (code) => (code === 'ar' ? 'ar-u-nu-latn' : code);
// Which space it is changes from one version of CLDR to the next, and the
// signs that say in which direction a number runs are ours to put.
const even = (s) => s.replace(/[\u202f\u00a0]/g, ' ').replace(/[\u200e\u200f\u061c]/g, '');

const NUMBERED = ['page 9', 'page 10', 'page 10b', 'Page 2', 'page 100', '7', '12', '1999',
    '_a', '-a', '[a]', '(1)', '~a', '#1', '$5', '€5', '1_a', '1-a', '1 a', '1.a', '1a', 'a…b', 'ab', 'a b', '“a”', '«a»', '…'];
// Some words of a language, longer than two letters and in its own script;
// in Chinese what stands between two marks.
const SCRIPT = {ar: 'Arabic', he: 'Hebrew', hi: 'Devanagari', ja: 'Katakana', ko: 'Hangul', ru: 'Cyrillic', uk: 'Cyrillic', zh: 'Han', 'zh-Hant': 'Han'};
function words(code) {
    const text = fs.readFileSync(path.join(__dirname, '../../tools/lang/data', `${code}.po`), 'utf8');
    const said = [...text.matchAll(/^msgstr(?:\[\d\])? "(.*)"$/gm)].map((m) => m[1]).join(' ');
    const script = SCRIPT[code] || 'Latin';
    const all = [...new Set(said.replace(/॰/g, ' ').match(new RegExp(`[\\p{Script=${script}}\\p{M}ー]{${SCRIPT[code] === 'Han' ? 2 : 3},}`, 'gu')))];
    const step = Math.max(1, Math.floor(all.length / 250));
    return all.filter((_, i) => i % step === 0);
}

for (const code of LANGUAGES) {
    const rules = new Intl.PluralRules(locale(code));
    const all = ['zero', 'one', 'two', 'few', 'many', 'other'];
    let names = all.filter((n) => rules.resolvedOptions().pluralCategories.includes(n));
    // "many" is for millions in Spanish, French, Italian and Portuguese,
    // and "other" for parts of one in Polish, Russian and Ukrainian.
    if (['es', 'fr', 'it', 'pt'].includes(code)) names = names.filter((n) => n !== 'many');
    const place = (n) => { const k = names.indexOf(rules.select(n)); return k < 0 ? names.indexOf('other') : k; };
    const row = [];
    for (let n = 0; n <= 220; n++) row.push(place(n));
    for (const n of MORE) row.push(place(n));
    console.log(`forms ${code} ${row.join('')}`);
    for (const n of NUMBERS) {
        const places = n.includes('.') ? n.length - n.indexOf('.') - 1 : 0;
        console.log(`number ${code} ${n}: ${even(new Intl.NumberFormat(locale(code), {minimumFractionDigits: places}).format(Number(n)))}`);
    }
    for (const n of [0, 45, 100]) console.log(`percent ${code} ${n}: ${even(new Intl.NumberFormat(locale(code), {style: 'percent'}).format(n / 100))}`);
    console.log(`order ${code} ${[...words(code), ...NUMBERED].sort(new Intl.Collator(code, {numeric: true}).compare).join('|')}`);
    const ways = {
        full: {dateStyle: 'full'}, long: {dateStyle: 'long'}, day: {weekday: 'long', day: 'numeric', month: 'long'}, month: {year: 'numeric', month: 'long'},
        short: {year: 'numeric', month: 'numeric', day: 'numeric'}, time: {timeStyle: 'short', hourCycle: 'h23'}, time_12: {hour: 'numeric', minute: '2-digit', hourCycle: code === 'ja' ? 'h11' : 'h12'},
    };
    // Newer versions of CLDR than node's write these in another way.
    if (code === 'ko' || code === 'tr') delete ways.short;
    for (const [way, options] of Object.entries(ways)) {
        const f = new Intl.DateTimeFormat(locale(code), {...options, timeZone: 'UTC', calendar: 'gregory'});
        for (const t of DAYS) console.log(`${way} ${code} ${t / 1000}: ${even(f.format(t))}`);
    }
}
