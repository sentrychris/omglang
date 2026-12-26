// 732 questions to `Intl`, for comparing the browser with node (or Chromium). A
// beginning for tests/browser/pages/js/intl.html: not a test yet.
//
//     node tests/browser/intl.js > node.txt
//     node tests/browser/intl.js --page > intl.html
//     bin/omg --build tools/browser/browser.omg browser
//     ./browser --console --dump intl.html 2>&1 | grep " => " > ours.txt
//     diff node.txt ours.txt
//
// What differs, and why, stands in tools/browser/intl/README.md.
if (typeof process != "undefined" && process.argv[2] == "--page") {
    console.log("<!DOCTYPE html><script>document.currentScript.remove();\n" + require("fs").readFileSync(__filename, "utf8").replace(/^if [^]*?^}\n/m, "") + "</script>");
    process.exit(0);
}
// ask(NAME, WORK): a line with what WORK gives, or the name of its error.
const ask = (name, work) => {
    let r;
    try { r = work(); r = typeof r == "string" ? r : JSON.stringify(r) } catch (e) { r = "! " + e.name }
    console.log(name + " => " + r);
};
const LANGUAGES = ["en", "de", "fr", "ar", "hi", "ja", "ru", "pl", "de-CH", "en-IN", "es", "sv", "fa", "th", "zh-Hant", "pt-BR", "he", "tr", "ko", "cy"];
const NUMBERS = [0, 1, -1, 2, 5, 1234.5, 1234567.891, 0.000012, 1e21, NaN, Infinity, -0];
const WAYS = [
    {}, {style: "percent"}, {style: "currency", currency: "EUR"},
    {style: "currency", currency: "JPY", currencyDisplay: "name"},
    {style: "currency", currency: "USD", currencySign: "accounting"},
    {style: "unit", unit: "kilometer-per-hour"}, {style: "unit", unit: "liter", unitDisplay: "long"},
    {notation: "compact"}, {notation: "compact", compactDisplay: "long"}, {notation: "scientific"},
    {notation: "engineering", maximumSignificantDigits: 3}, {minimumFractionDigits: 2, maximumFractionDigits: 2},
    {useGrouping: false}, {signDisplay: "always"}, {roundingMode: "floor", maximumFractionDigits: 0}];
const NAMES = [["language", "de-AT"], ["language", "fr"], ["region", "US"], ["region", "419"], ["script", "Cyrl"], ["currency", "EUR"], ["calendar", "roc"], ["dateTimeField", "weekday"]];

for (const l of LANGUAGES) {
    WAYS.forEach((way, i) => ask(`number ${l} ${i}`, () => NUMBERS.map(x => new Intl.NumberFormat(l, way).format(x)).join(" | ")));
}
for (const l of LANGUAGES) {
    ask(`plural ${l}`, () => [0, 1, 2, 3, 5, 11, 21, 100, 1.5].map(x => new Intl.PluralRules(l).select(x)).join());
    ask(`ordinal ${l}`, () => [0, 1, 2, 3, 4, 11, 21, 22, 103].map(x => new Intl.PluralRules(l, {type: "ordinal"}).select(x)).join());
    for (const style of ["long", "short", "narrow"]) {
        for (const type of ["conjunction", "disjunction", "unit"]) {
            ask(`list ${l} ${style} ${type}`, () => [["a", "b", "c"], ["a", "b"]].map(x => new Intl.ListFormat(l, {style, type}).format(x)).join(" / "));
        }
        for (const numeric of ["always", "auto"]) {
            ask(`since ${l} ${style} ${numeric}`, () => ["second", "day", "week", "month", "quarter", "year"].map(
                unit => [-2, -1, 0, 1, 5].map(x => new Intl.RelativeTimeFormat(l, {style, numeric}).format(x, unit)).join()).join(" | "));
        }
    }
    ask(`names ${l}`, () => NAMES.map(([type, code]) => new Intl.DisplayNames(l, {type}).of(code)).join(" | "));
    ask(`settings ${l}`, () => ["NumberFormat", "PluralRules", "ListFormat", "RelativeTimeFormat"].map(kind => new Intl[kind](l).resolvedOptions()));
    ask(`parts ${l}`, () => new Intl.NumberFormat(l, {style: "currency", currency: "EUR"}).formatToParts(-1234.5));
    ask(`range ${l}`, () => new Intl.NumberFormat(l, {style: "currency", currency: "EUR"}).formatRange(3, 5) + " " + new Intl.NumberFormat(l).formatRange(2.9, 3.1));
}
ask("canonical", () => Intl.getCanonicalLocales(["EN-us", "zh-hant-tw", "iw", "sr-latn-RS", "en-u-nu-latn-ca-gregory"]));
ask("not canonical", () => Intl.getCanonicalLocales("a_b"));
ask("supported", () => Intl.NumberFormat.supportedLocalesOf(["de", "xx", "tlh", "en-GB"]));
for (const kind of ["Locale", "supportedValuesOf", "Collator", "Segmenter", "DateTimeFormat", "DurationFormat"]) {
    ask("is there " + kind, () => typeof Intl[kind]);
}
ask("toLocaleString", () => (1234567.5).toLocaleString("de"));
ask("toLocaleDateString", () => new Date(0).toLocaleDateString("de", {timeZone: "UTC"}));
ask("localeCompare", () => ["z", "\u00e4", "a"].sort((a, b) => a.localeCompare(b, "sv")).join());
