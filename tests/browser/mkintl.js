// Writes tools/browser/intl/data.omg: what `Intl` knows about languages and countries.
//
//     node tests/browser/mkintl.js FOLDER > tools/browser/intl/data.omg
//
// FOLDER has the packages of Unicode's Common Locale Data Repository (CLDR), version
// 48.2.0, from npm, each unpacked in a folder of its name without "cldr-": core, bcp47,
// dates-full, numbers-full, localenames-full, units-full, misc-full, cal-buddhist-full and
// cal-persian-full.
//
// What it writes are texts, packed with Brotli and written as Base64. A text has a line for
// each fact: its key and the values, with tabs between them. There are two texts for each
// language, one with what most pages need ("de") and one with names of languages, countries,
// currencies, units and time zones ("de+"). A line "= de-AT<tab>de" begins what is different
// in Austria. A key without values is not there although the language around it has it. Three
// more texts are not about one language: "core", "tags" (how languages are named) and "zones".
"use strict";
const fs = require("fs"), zlib = require("zlib"), path = require("path");
const from = process.env.CLDR || process.argv[2];
const read = p => JSON.parse(fs.readFileSync(path.join(from, p), "utf8"));
const there = p => fs.existsSync(path.join(from, p));

// What can be asked for: the languages and countries of Chromium 159, those whose
// `new Intl.DateTimeFormat(TAG).resolvedOptions().locale` is TAG itself. Without the few
// countries whose language Chromium does not know (ckb-IR, sq-XK).
const TAGS = `
af: NA ZA
ak: GH
am: ET
ar: 001 AE BH DJ DZ EG EH ER IL IQ JO KM KW LB LY MA MR OM PS QA SA SD SO SS SY TD TN YE
az: AZ Cyrl Cyrl-AZ
bg: BG
bn: BD IN
bs: BA Cyrl Cyrl-BA
ca: AD ES FR IT
cs: CZ
da: DK GL
de: AT BE CH DE IT LI LU
el: CY GR
en: 150 001 AE AG AI AS AT AU BB BE BI BM BS BW BZ CA CC CH CK CM CX CY CZ DE DG DK DM EE ER ES FI FJ FK FM FR GB GD GE GG GH GI GM GS GU GY HK HU ID IE IL IM IN IO IT JE JM JP KE KI KN KY LC LR LS LT LV MG MH MO MP MS MT MU MV MW MY NA NF NG NL NO NR NU NZ PG PH PK PL PN PR PT PW RO RW SB SC SD SE SG SH SI SK SL SS SX SZ TC TK TO TT TV TZ UA UG UM US VC VG VI VU WS ZA ZM ZW
es: 419 AR BO BR BZ CL CO CR CU DO EA EC ES GQ GT HN IC MX NI PA PE PH PR PY SV US UY VE
et: EE
fa: AF IR
fi: FI
fil: PH
fr: BE BF BI BJ BL CA CD CF CG CH CI CM DJ DZ FR GA GF GN GP GQ HT KM LU MA MC MF MG ML MQ MR MU NC NE PF PM RE RW SC SN SY TD TG TN VU WF YT
gu: IN
he: IL
hi: IN Latn Latn-IN
hr: BA HR
hu: HU
id: ID
it: CH IT SM VA
ja: JP
kk: CN Arab Arab-CN
kn: IN
ko: CN KP KR
kok: IN Latn Latn-IN
lt: LT
lv: LV
ml: IN
mr: IN
ms: BN ID MY SG
nb:
nl: AW BE BQ CW NL SR SX
no: NO
pa: PK Arab Arab-PK
pl: PL
pt: AO BR CH CV GQ GW LU MO MZ PT ST TL
ro: MD RO
ru: BY KG KZ MD RU UA
sd: IN Deva Deva-IN
sk: SK
sl: SI
sr: BA ME RS XK Cyrl Cyrl-BA Cyrl-ME Cyrl-RS Cyrl-XK Latn Latn-BA Latn-ME Latn-RS Latn-XK
sv: AX FI SE
sw: CD KE TZ UG
ta: IN LK MY SG
te: IN
th: TH
tr: CY TR
uk: UA
ur: IN PK
uz: AF UZ Arab Arab-AF Cyrl Cyrl-UZ
vi: VN
zh: CN HK MO MY SG TW Hans Hans-CN Hans-HK Hans-MO Hans-MY Hans-SG Hant Hant-HK Hant-MO Hant-MY Hant-TW`.trim().split("\n").flatMap(l => { const [lang, rest] = l.split(":"); return [lang, ...rest.trim().split(" ").filter(x => x).map(r => lang + "-" + r)]; });
const LANGUAGES = [...new Set(TAGS.map(t => t.split("-")[0]))];
const FORMS = ["zero", "one", "two", "few", "many", "other"];
const UNITS = { acre: "area", hectare: "area", bit: "digital", byte: "digital", gigabit: "digital", gigabyte: "digital", kilobit: "digital", kilobyte: "digital", megabit: "digital", megabyte: "digital", petabyte: "digital", terabit: "digital", terabyte: "digital", celsius: "temperature", fahrenheit: "temperature", degree: "angle", centimeter: "length", foot: "length", inch: "length", kilometer: "length", meter: "length", mile: "length", "mile-scandinavian": "length", millimeter: "length", yard: "length", day: "duration", hour: "duration", microsecond: "duration", millisecond: "duration", minute: "duration", month: "duration", nanosecond: "duration", second: "duration", week: "duration", year: "duration", "fluid-ounce": "volume", gallon: "volume", liter: "volume", milliliter: "volume", gram: "mass", kilogram: "mass", ounce: "mass", pound: "mass", stone: "mass", percent: "concentr" };
const TOGETHER = { "speed-kilometer-per-hour": "kilometer-per-hour", "speed-mile-per-hour": "mile-per-hour", "speed-meter-per-second": "meter-per-second", "consumption-liter-per-kilometer": "liter-per-kilometer", "consumption-mile-per-gallon": "mile-per-gallon" };
const FIELDS = ["year", "quarter", "month", "week", "day", "hour", "minute", "second"];
const PERIODS = ["midnight", "am", "noon", "pm", "morning1", "morning2", "afternoon1", "afternoon2", "evening1", "evening2", "night1", "night2"];
const WIDTHS = { w: "wide", a: "abbreviated", s: "short", n: "narrow" };

const core = n => read("core/supplemental/" + n + ".json").supplemental;
const metaZones = core("metaZones").metaZones, zoneInfo = {};
(function walk(o, name) {
    for (const k in o) if (Array.isArray(o[k])) zoneInfo[name + k] = o[k]; else walk(o[k], name + k + "/");
})(metaZones.metazoneInfo.timezone, "");
const regions = core("currencyData").currencyData.region;
const CURRENCIES = [...new Set(Object.values(regions).flat().flatMap(e => Object.keys(e).filter(c => !e[c]._to)).concat("ANG BGN CUC HRK SLL SVC XDR XSU ZWL".split(" ")))].sort();
const USED = new Set(Object.values(zoneInfo).map(l => l[l.length - 1].usesMetazone).filter(m => !m._to).map(m => m._mzone));

// --- one language or country ------------------------------------------------------------------

function facts(tag) {
    const main = new Map(), names = new Map();
    const put = (map, key, values) => { const v = [].concat(values).map(x => x === undefined ? "" : String(x)); if (v.some(x => x != "")) { if (v.some(x => /[\t\n]/.test(x))) throw new Error("a tab in " + tag + " " + key); map.set(key, v.join("\t")); } };
    const get = (pack, file, ...keys) => { if (!there(pack + "/main/" + tag + "/" + file + ".json")) return {}; let o = read(pack + "/main/" + tag + "/" + file + ".json").main[tag]; for (const k of keys) o = o && o[k]; return o || {}; };
    const forms = (o, prefix) => FORMS.map(f => o[prefix + f]);
    // a pattern for each form of a word: those that are as `other` are left out
    const each = o => { const all = forms(o, ""); return all.map((v, i) => i < 5 && v === all[5] ? undefined : v); };

    // numbers
    const n = get("numbers-full", "numbers", "numbers"), system = n.defaultNumberingSystem;
    put(main, "ns", system); put(main, "group", n.minimumGroupingDigits);
    for (const s of new Set(["latn", system, ...Object.keys(n).filter(k => k.startsWith("symbols-")).map(k => k.slice("symbols-numberSystem-".length))])) {
        const y = n["symbols-numberSystem-" + s], c = n["currencyFormats-numberSystem-" + s], d = n["decimalFormats-numberSystem-" + s], m = n["miscPatterns-numberSystem-" + s];
        put(main, s, [y.decimal, y.group, y.minusSign, y.plusSign, y.percentSign, y.exponential, y.infinity, y.nan, y.approximatelySign, y.timeSeparator, y.superscriptingExponent, y.currencyDecimal, y.currencyGroup]);
        put(main, s + ".number", [d.standard, n["percentFormats-numberSystem-" + s].standard, n["scientificFormats-numberSystem-" + s].standard, m.range, m.approximately]);
        put(main, s + ".money", [c.standard, c["standard-alphaNextToNumber"], c.accounting, c["accounting-alphaNextToNumber"], c.currencySpacing.beforeCurrency.insertBetween, c.currencySpacing.afterCurrency.insertBetween]);
        put(main, s + ".named", each(Object.fromEntries(FORMS.map(f => [f, c["unitPattern-count-" + f]]))));
        const shorter = (key, o, tail) => { const by = {}; for (const f of FORMS) { const l = []; for (let e = 3; e < 15 || o["1" + "0".repeat(e) + "-count-other" + tail]; e++) l.push(o["1" + "0".repeat(e) + "-count-" + f + tail]); by[f] = l; } if (o["1000-count-1" + tail]) put(main, s + "." + key + ".1", o["1000-count-1" + tail]); for (const f of FORMS) if (by[f].some((v, i) => v !== undefined && (f == "other" || v !== by.other[i]))) put(main, s + "." + key + "." + f, by[f]); };
        shorter("short", d.short.decimalFormat, ""); shorter("long", d.long.decimalFormat, "");
        shorter("dear", c.short ? c.short.standard : {}, ""); shorter("dearalpha", c.short ? c.short.standard : {}, "-alt-alphaNextToNumber");
    }
    const money = get("numbers-full", "currencies", "numbers", "currencies");
    for (const c of CURRENCIES) if (money[c]) put(main, "$" + c, [money[c].symbol != c ? money[c].symbol : "", money[c]["symbol-alt-narrow"], money[c].decimal, money[c].group]);
    for (const c of CURRENCIES) if (money[c]) { const f = each(Object.fromEntries(FORMS.map(f => [f, money[c]["displayName-count-" + f]]))); if (f.every(x => x === undefined)) f.length = 0; if (f.length && f[5] === money[c].displayName) f[5] = "="; put(names, "$" + c, [money[c].displayName, ...f]); }

    // lists
    const lists = get("misc-full", "listPatterns", "listPatterns");
    for (const k in lists) put(main, "list" + k.slice("listPattern-type-standard".length - (k.includes("standard") ? 0 : "standard".length)).replace(/^-?/, "."), [lists[k]["2"], lists[k].start, lists[k].middle, lists[k].end]);

    // dates
    const g = get("dates-full", "ca-gregorian", "dates", "calendars", "gregorian");
    dates(g, "");
    if (tag.split("-")[0] == "th") dates(get("cal-buddhist-full", "ca-buddhist", "dates", "calendars", "buddhist"), "buddhist.");
    if (tag.split("-")[0] == "fa") dates(get("cal-persian-full", "ca-persian", "dates", "calendars", "persian"), "persian.");
    function dates(g, cal) {
        if (!g.months) return;
        const day = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"];
        for (const [name, o, keys] of [["month", g.months, Object.keys(g.months.format.wide)], ["day", g.days, day], ["period", g.dayPeriods, PERIODS]]) for (const w in WIDTHS) {
            const f = o.format[WIDTHS[w]], s = o["stand-alone"][WIDTHS[w]];
            if (!f) continue;
            put(main, cal + name + "." + w, keys.map(k => f[k])); if (keys.some(k => s[k] !== f[k])) put(main, cal + name + ".alone." + w, keys.map(k => s[k]));
        }
        for (const [w, k] of [["w", "eraNames"], ["a", "eraAbbr"], ["n", "eraNarrow"]]) put(main, cal + "era." + w, Object.keys(g.eras[k]).filter(e => !e.includes("alt")).map(e => g.eras[k][e]));
        const four = o => ["full", "long", "medium", "short"].map(k => typeof o[k] == "string" ? o[k] : o[k]._value);
        put(main, cal + "date", four(g.dateFormats)); put(main, cal + "time", four(g.timeFormats)); put(main, cal + "join", four(g.dateTimeFormats));
        if (g["dateTimeFormats-atTime"]) put(main, cal + "at", four(g["dateTimeFormats-atTime"].standard));
        const av = g.dateTimeFormats.availableFormats; put(main, cal + "some", Object.keys(av).filter(k => !k.includes("count") && !k.includes("alt")).flatMap(k => [k, av[k]]));
        const iv = g.dateTimeFormats.intervalFormats; put(main, cal + "span", iv.intervalFormatFallback);
        for (const k in iv) if (k != "intervalFormatFallback") put(main, cal + "span." + k, Object.keys(iv[k]).filter(f => !f.includes("alt")).flatMap(f => [f, iv[k][f]]));
        const ap = g.dateTimeFormats.appendItems; put(main, cal + "more", ["Era", "Year", "Quarter", "Month", "Week", "Day-Of-Week", "Day", "Hour", "Minute", "Second", "Timezone"].map(k => ap[k]));
    }
    const fields = get("dates-full", "dateFields", "dates", "fields");
    for (const [w, tail] of [["w", ""], ["s", "-short"], ["n", "-narrow"]]) put(main, "fields." + w, ["era", "year", "quarter", "month", "week", "weekday", "day", "dayperiod", "hour", "minute", "second", "zone"].map(k => (fields[k + tail] || {}).displayName));
    for (const f of FIELDS) for (const [w, tail] of [["w", ""], ["s", "-short"], ["n", "-narrow"]]) {
        const o = fields[f + tail]; if (!o) continue;
        put(main, "ago." + f + "." + w, each(Object.fromEntries(FORMS.map(x => [x, o["relativeTime-type-past"]["relativeTimePattern-count-" + x]]))));
        put(main, "in." + f + "." + w, each(Object.fromEntries(FORMS.map(x => [x, o["relativeTime-type-future"]["relativeTimePattern-count-" + x]]))));
        put(main, "near." + f + "." + w, [-2, -1, 0, 1, 2].map(k => o["relative-type-" + k]));
    }

    // units
    const units = get("units-full", "units", "units");
    for (const [w, k] of [["w", "long"], ["s", "short"], ["n", "narrow"]]) {
        const o = units[k]; if (!o) continue;
        put(names, "per." + w, o.per.compoundUnitPattern);
        const one = (key, x) => put(names, key + "." + w, [x.perUnitPattern, ...each(Object.fromEntries(FORMS.map(f => [f, x["unitPattern-count-" + f]])))]);
        for (const u in UNITS) one(u, o[UNITS[u] + "-" + u]);
        for (const u in TOGETHER) if (o[u]) one(TOGETHER[u], o[u]);
    }

    // time zones
    const z = get("dates-full", "timeZoneNames", "dates", "timeZoneNames");
    put(main, "zone", [z.hourFormat, z.gmtFormat, z.gmtZeroFormat, z.regionFormat, z["regionFormat-type-standard"], z["regionFormat-type-daylight"], z.fallbackFormat]);
    for (const m in z.metazone || {}) if (USED.has(m)) for (const w of ["long", "short"]) if (z.metazone[m][w]) put(names, "@" + m + (w == "long" ? "" : ".s"), ["generic", "standard", "daylight"].map(k => z.metazone[m][w][k]));
    (function walk(o, name) { for (const k in o) if (o[k].exemplarCity || o[k].long || o[k].short || o[k]._type) { const at = name + k, x = o[k]; if (x.exemplarCity && x.exemplarCity != at.split("/").pop().replace(/_/g, " ")) put(names, "/" + at, x.exemplarCity); for (const w of ["long", "short"]) if (x[w]) put(names, "@" + at + (w == "long" ? "" : ".s"), ["generic", "standard", "daylight"].map(k => x[w][k])); } else walk(o[k], name + k + "/"); })(z.zone || {}, "");

    // names
    const shown = get("localenames-full", "localeDisplayNames", "localeDisplayNames");
    put(names, "said", [shown.localeDisplayPattern && shown.localeDisplayPattern.localePattern, shown.localeDisplayPattern && shown.localeDisplayPattern.localeSeparator]);
    const list = (key, o, keep) => { const by = {}; for (const k in o) { const [code, , alt] = k.split(/-(alt)-/); if (keep(code) && (alt || o[k] != code)) (by[alt || ""] = by[alt || ""] || []).push(code, o[k]); } for (const a in by) if (["", "short", "long", "menu"].includes(a)) put(names, key + (a && "." + a), by[a]); };
    list("language", get("localenames-full", "languages", "localeDisplayNames", "languages"), k => /^[a-z]{2}(-|$)/.test(k) || KNOWN.has(k));
    list("region", get("localenames-full", "territories", "localeDisplayNames", "territories"), k => /^([A-Z]{2}|\d{3})$/.test(k));
    list("script", get("localenames-full", "scripts", "localeDisplayNames", "scripts"), k => SCRIPTS.has(k));
    if (shown.types && shown.types.calendar) put(names, "calendar", Object.entries(shown.types.calendar).flat());
    return [main, names];
}

// Languages whose names are told: those with two letters, and of the others these.
const KNOWN = new Set("ace ang arc ast awa bal ban bho bin brx byn ceb chr ckb cop crh csb doi dsb egy enm fil fro frm fur gez goh got grc gsw haw hak hif hsb hup ilo inh jbo kab kbd kea kha kmr kok krl kru lad lez lij lmo lou lus lzh mad mag mai mak man mdf mic min mni moh mos mul mus mwl myv nan nap nds nds-NL new nog non nqo nso pag pam pap pau pcm pdt peo pms prg raj rap rhg root rom rup sah sat scn sco sga sgs smn sms srn swb syc syr szl tet tig tlh tok tpi trv tyv udm uga vai vec vep vls vro wuu xal yrl yue yue-Hans yue-Hant zgh zun zxx".split(" "));
const SCRIPTS = new Set("Adlm Arab Aran Armn Beng Bopo Brai Cans Cher Copt Cyrl Deva Egyp Ethi Geor Goth Grek Gujr Guru Hanb Hang Hani Hans Hant Hebr Hira Hrkt Jpan Kana Khmr Knda Kore Laoo Latn Limb Mlym Mong Mymr Nkoo Olck Orya Phnx Rohg Runr Samr Sinh Sund Syrc Taml Telu Tfng Thaa Thai Tibt Xsux Yiii Zinh Zmth Zsye Zsym Zxxx Zyyy Zzzz".split(" "));

// --- texts ------------------------------------------------------------------------------------

const maximal = core("likelySubtags").likelySubtags, parents = core("parentLocales").parentLocales.parentLocale;
const dirs = new Set(fs.readdirSync(path.join(from, "dates-full/main")));

// "zh-TW" is "zh-Hant-TW" in full.
function whole(tag) {
    const [lang, ...rest] = tag.split("-"), script = rest.find(x => x.length == 4), region = rest.find(x => x.length < 4);
    const likely = (region && !script && maximal[lang + "-" + region]) || (script && maximal[lang + "-" + script]) || maximal[lang];
    const [l, s, r] = likely.split("-");
    return [lang, script || s, region || r];
}
// The folder that knows most about a tag: of its script, and of its country if there is one.
function section(tag) {
    const [lang, script, region] = whole(tag);
    const plain = whole(lang)[1] == script, said = tag.split("-").some(x => x.length < 4 && x != lang);
    const tries = [];
    if (said) { tries.push(lang + "-" + script + "-" + region); if (plain) tries.push(lang + "-" + region); }
    tries.push(lang + "-" + script); if (plain) tries.push(lang);
    return tries.find(t => dirs.has(t));
}
const up = s => { const p = parents[s] || s.split("-").slice(0, -1).join("-"); return p == "root" || p == "und" ? "" : p; };

const text = map => [...map].map(([k, v]) => k + "\t" + v).join("\n");
const texts = {};
const sections = {};
for (const lang of LANGUAGES) {
    const need = new Set();
    for (const t of TAGS) if (t.split("-")[0] == lang) for (let s = section(t); s && !need.has(s); s = up(s)) need.add(s);
    const order = [...need].sort((a, b) => depth(a) - depth(b) || (a < b ? -1 : 1));
    function depth(s) { let n = 0; for (; s; s = up(s)) n++; return n; }
    const known = {}, out = [[], []];
    for (const s of order) {
        known[s] = facts(s); sections[s] = up(s);
        const above = known[up(s)];
        known[s].forEach((map, i) => {
            const own = new Map([...map].filter(([k, v]) => !above || above[i].get(k) !== v));
            if (above) for (const k of above[i].keys()) if (!map.has(k)) own.set(k, "");
            out[i].push("= " + s + "\t" + up(s) + (own.size ? "\n" + text(own) : ""));
        });
    }
    texts[lang] = out[0].join("\n"); texts[lang + "+"] = out[1].join("\n");
}

// what holds for countries and languages
const all = new Map(), put = (k, ...v) => all.set(k, v.join("\t"));
const hours = core("timeData").timeData, cycle = { h: "h12", H: "h23", K: "h11", k: "h24" };
for (const t of TAGS) {
    const [lang, script, region] = whole(t), h = hours[lang + "_" + region] || hours[lang + "-" + region] || hours[region] || hours["001"], s = section(t);
    put("tag." + t, s, lang == "th" ? "buddhist" : ["AF", "IR"].includes(region) ? "persian" : "gregory", read("numbers-full/main/" + s + "/numbers.json").main[s].numbers.defaultNumberingSystem, cycle[h._preferred]);
}
for (const s in sections) if (sections[s]) put("up." + s, sections[s]);
for (const r in hours) put("hours." + r.replace("_", "-"), cycle[hours[r]._preferred], [...new Set(hours[r]._allowed.split(" ").map(x => cycle[x[0]]))].join(" "));
const week = core("weekData").weekData, days = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"], day = x => x === undefined ? "" : days.indexOf(x);
for (const r of new Set(Object.values(week).flatMap(o => Object.keys(o)))) if (/^([A-Z]{2}|001)$/.test(r)) put("week." + r, day(week.firstDay[r]), week.minDays[r] || "", day(week.weekendStart[r]), day(week.weekendEnd[r]));
const cals = core("calendarPreferenceData").calendarPreferenceData; for (const r in cals) put("calendars." + r, cals[r].map(c => c == "gregorian" ? "gregory" : c).join(" "));
const rules = (name, o) => { for (const l in o) if (LANGUAGES.includes(l) || l == "pt-PT") put(name + "." + l, ...FORMS.map(f => (o[l]["pluralRule-count-" + f] || "").replace(/@.*/, "").trim())); };
rules("plural", core("plurals")["plurals-type-cardinal"]); rules("ordinal", core("ordinals")["plurals-type-ordinal"]);
const pairs = core("pluralRanges").plurals || core("pluralRanges")["plurals"]; for (const l in pairs) if (LANGUAGES.includes(l)) put("range." + l, Object.entries(pairs[l]).map(([k, v]) => k.replace(/pluralRange-start-(\w+)-end-(\w+)/, "$1 $2") + " " + v).join("\t"));
const parts = core("dayPeriods").dayPeriodRuleSet; for (const l in parts) if (LANGUAGES.includes(l)) put("periods." + l, Object.entries(parts[l]).map(([k, v]) => k + " " + (v._at || v._from + " " + v._before)).join("\t"));
const systems = core("numberingSystems").numberingSystems; for (const n in systems) if (systems[n]._type == "numeric") put("digits." + n, [...systems[n]._digits].join(""));
const cents = core("currencyData").currencyData.fractions; for (const c in cents) if (cents[c]._digits != "2") put("cents." + c, cents[c]._digits);
put("currencies", CURRENCIES.join(" "));
texts.core = text(all); all.clear();

// how languages are named
const other = core("aliases").metadata.alias, dashes = x => x.replace(/_/g, "-");
for (const [name, o] of [["language", other.languageAlias], ["script", other.scriptAlias], ["region", other.territoryAlias], ["variant", other.variantAlias], ["place", other.subdivisionAlias]]) for (const k in o) put(name + "." + dashes(k), dashes(o[k]._replacement));
for (const f of ["calendar", "collation", "number", "segmentation", "timezone", "measure", "currency"]) { const u = read("bcp47/bcp47/" + f + ".json").keyword.u; for (const k in u) for (const t in u[k]) { const x = u[k][t]; if (t[0] == "_" || typeof x != "object") continue; const now = x._preferred; if (now) put("type." + k + "." + t, now); if (x._alias && k != "tz") for (const a of x._alias.split(" ")) if (a != t) put("type." + k + "." + a.toLowerCase(), now || t); } }
for (const k in maximal) put("likely." + k, maximal[k]);
texts.tags = text(all); all.clear();

// time zones
const zones = read("bcp47/bcp47/timezone.json").keyword.u.tz;
for (const t in zones) {
    const names = zones[t]._alias; if (!names || zones[t]._preferred) continue;
    const list = names.split(" "), id = list[0], country = zones[t]._region || (t.length == 5 ? t.slice(0, 2).toUpperCase() : "");
    const used = (zoneInfo[id] || []).map(x => x.usesMetazone).map(x => [x._mzone, x._from || "", x._to || ""].join(","));
    put("zone." + id, country, used.join(";"));
    for (const a of list.slice(1)) put("zone." + a, "=", id);
}
const first = core("primaryZones").primaryZones; for (const c in first) put("primary." + c, first[c]);
const golden = {}; for (const { mapZone: z } of metaZones.metazones) (golden[z._other] = golden[z._other] || []).push(z._territory + "=" + z._type);
for (const m in golden) put("meta." + m, golden[m].join("\t"));
texts.zones = text(all);

// --- the file ---------------------------------------------------------------------------------

const Q = zlib.constants, out = [`;;;omg

# tools/browser/intl/data.omg
#
# What \`Intl\` knows about languages and countries, from Unicode's Common Locale Data
# Repository (CLDR) 48.2.0. The licence is in ../LICENSE-unicode.txt.
#
# Written by tests/browser/mkintl.js, which says what the texts are like: do not edit, run
# that again. Each is packed with Brotli, and written as Base64 behind its length.

alloc ALL := {`];
let sum = 0, plain = 0;
for (const name of Object.keys(texts).sort()) {
    const b = Buffer.from(texts[name], "utf8"), p = zlib.brotliCompressSync(b, { params: { [Q.BROTLI_PARAM_QUALITY]: 11, [Q.BROTLI_PARAM_LGWIN]: 24, [Q.BROTLI_PARAM_SIZE_HINT]: b.length } });
    sum += p.length; plain += b.length; if (process.env.SIZES) console.error(name, b.length, p.length);
    out.push(`    ${JSON.stringify(name)}: [${b.length}, ${JSON.stringify(p.toString("base64"))}],`);
}
out.push("}", "", "proc text(name) { return has_key(ALL, name) ? ALL[name] : false }", "");
if (process.env.PLAIN) for (const n in texts) fs.writeFileSync(path.join(process.env.PLAIN, n + ".txt"), texts[n]);
process.stdout.write(out.join("\n")); console.error(`${Object.keys(texts).length} texts, ${plain} bytes, packed ${sum}`);
