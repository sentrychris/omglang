// Writes tools/browser/intl/data.omg: what `Intl` knows about languages and countries.
//
//     node tests/browser/mkintl.js FOLDER > tools/browser/intl/data.omg
//
// FOLDER has the packages of Unicode's Common Locale Data Repository (CLDR), version
// 48.2.0, from npm, each unpacked in a folder of its name without "cldr-": core, bcp47,
// dates-full, numbers-full, localenames-full, units-full, misc-full, and cal-*-full for each
// of buddhist, chinese, coptic, dangi, ethiopic, hebrew, indian, islamic, japanese, persian
// and roc.
//
// What it writes are texts, packed with Brotli and written as Base64. A text has a line for
// each fact: its key and the values, with tabs between them. There are three texts for each
// language: what most pages need ("de"), names of languages, countries, currencies, units
// and time zones ("de+"), and calendars besides our own ("de*"). A line "= de-AT<tab>de"
// begins what is different in Austria. A key without values is not there although the
// language around it has it. Four more texts are not about one language: "core", "tags"
// (how languages are named), "zones", and "others", what most languages say of the other
// calendars.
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

// The calendars besides our own, and what each takes from which other: names from ours, and
// patterns from "generic", but for the Chinese, whose patterns are its own.
const CALENDARS = [["generic", "dates-full"], ...["buddhist", "chinese", "coptic", "dangi", "ethiopic", "ethiopic-amete-alem", "hebrew", "indian", "islamic", "japanese", "persian", "roc"].map(c => [c, "cal-" + c.replace("-amete-alem", "") + "-full"])];
const NEXT = { generic: "", dangi: "chinese", "ethiopic-amete-alem": "ethiopic" };
// What there is for dates as ISO 8601 writes them, in all languages. It is not in the packages
// from npm: this is from root.txt of ICU 78.
const ISO = {
    "time": "HH:mm:ss zzzz|HH:mm:ss z|HH:mm:ss|HH:mm",
    "date": "y MMMM d, EEEE|y MMMM d|y MMM d|y-MM-dd",
    "join": "{1} {0}|{1} {0}|{1} {0}|{1} {0}",
    "some": "Bh|h B|Bhm|h:mm B|Bhms|h:mm:ss B|E|ccc|EBhm|E h:mm B|EBhms|E h:mm:ss B|EHm|E HH:mm|EHms|E HH:mm:ss|Ed|d, E|Ehm|E h:mm a|Ehms|E h:mm:ss a|Gy|G y|GyMMM|G y MMM|GyMMMEd|G y MMM d, E|GyMMMd|G y MMM d|GyMd|G y-MM-dd|H|HH|Hm|HH:mm|Hms|HH:mm:ss|Hmsv|HH:mm:ss v|Hmv|HH:mm v|M|L|MEd|MM-dd, E|MMM|LLL|MMMEd|MMM d, E|MMMMW|MMMM 'week' W|MMMMd|MMMM d|MMMd|MMM d|Md|MM-dd|d|d|h|h a|hm|h:mm a|hms|h:mm:ss a|hmsv|h:mm:ss a v|hmv|h:mm a v|ms|mm:ss|y|y|yM|y-MM|yMEd|y-MM-dd, E|yMMM|y MMM|yMMMEd|y MMM d, E|yMMMM|y MMMM|yMMMd|y MMM d|yMd|y-MM-dd|yQQQ|y QQQ|yQQQQ|y QQQQ|yw|Y 'week' w",
    "more": "{1} {0}|{1} {0}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} ({2}: {1})|{0} {1}",
    "span": "{0} – {1}",
    "span.Bh": "B|h B – h B|h|h–h B",
    "span.Bhm": "B|h:mm B – h:mm B|h|h:mm–h:mm B|m|h:mm–h:mm B",
    "span.Gy": "G|G y – G y|y|y–y",
    "span.GyM": "G|G y-MM – G y-MM|M|G y-MM – y-MM|y|G y-MM – y-MM",
    "span.GyMEd": "G|G y-MM-dd, E – G y-MM-dd, E|M|G y-MM-dd, E – y-MM-dd, E|d|G y-MM-dd, E – y-MM-dd, E|y|G y-MM-dd, E – y-MM-dd, E",
    "span.GyMMM": "G|G y MMM – G y MMM|M|G y MMM–MMM|y|G y MMM – y MMM",
    "span.GyMMMEd": "G|G y MMM d, E – G y MMM d, E|M|G y MMM d, E – MMM d, E|d|G y MMM d, E – MMM d, E|y|G y MMM d, E – y MMM d, E",
    "span.GyMMMd": "G|G y MMM d – G y MMM d|M|G y MMM d – MMM d|d|G y MMM d–d|y|G y MMM d – y MMM d",
    "span.GyMd": "G|G y-MM-dd – G y-MM-dd|M|G y-MM-dd – y-MM-dd|d|G y-MM-dd – y-MM-dd|y|G y-MM-dd – y-MM-dd",
    "span.H": "H|HH–HH",
    "span.Hm": "H|HH:mm–HH:mm|m|HH:mm–HH:mm",
    "span.Hmv": "H|HH:mm–HH:mm v|m|HH:mm–HH:mm v",
    "span.Hv": "H|HH–HH v",
    "span.M": "M|MM–MM",
    "span.MEd": "M|MM-dd, E – MM-dd, E|d|MM-dd, E – MM-dd, E",
    "span.MMM": "M|LLL–LLL",
    "span.MMMEd": "M|MMM d, E – MMM d, E|d|MMM d, E – MMM d, E",
    "span.MMMd": "M|MMM d – MMM d|d|MMM d–d",
    "span.Md": "M|MM-dd – MM-dd|d|MM-dd – MM-dd",
    "span.d": "d|d–d",
    "span.h": "a|h a – h a|h|h–h a",
    "span.hm": "a|h:mm a – h:mm a|h|h:mm–h:mm a|m|h:mm–h:mm a",
    "span.hmv": "a|h:mm a – h:mm a v|h|h:mm–h:mm a v|m|h:mm–h:mm a v",
    "span.hv": "a|h a – h a v|h|h–h a v",
    "span.y": "y|y–y",
    "span.yM": "M|y-MM – y-MM|y|y-MM – y-MM",
    "span.yMEd": "M|y-MM-dd, E – y-MM-dd, E|d|y-MM-dd, E – y-MM-dd, E|y|y-MM-dd, E – y-MM-dd, E",
    "span.yMMM": "M|y MMM–MMM|y|y MMM – y MMM",
    "span.yMMMEd": "M|y MMM d, E – MMM d, E|d|y MMM d, E – MMM d, E|y|y MMM d, E – y MMM d, E",
    "span.yMMMM": "M|y MMMM–MMMM|y|y MMMM – y MMMM",
    "span.yMMMd": "M|y MMM d – MMM d|d|y MMM d–d|y|y MMM d – y MMM d",
    "span.yMd": "M|y-MM-dd – y-MM-dd|d|y-MM-dd – y-MM-dd|y|y-MM-dd – y-MM-dd"
};

const core = n => read("core/supplemental/" + n + ".json").supplemental;
const metaZones = core("metaZones").metaZones, zoneInfo = {};
(function walk(o, name) {
    for (const k in o) if (Array.isArray(o[k])) zoneInfo[name + k] = o[k]; else walk(o[k], name + k + "/");
})(metaZones.metazoneInfo.timezone, "");
// Morocco went back to the time of Greenwich in 2026. CLDR 48.2 is older than that.
for (const id of ["Africa/Casablanca", "Africa/El_Aaiun"]) if (zoneInfo[id][zoneInfo[id].length - 1].usesMetazone._to) zoneInfo[id].push({ usesMetazone: { _mzone: "Europe_Western", _from: "2026-09-20 01:00" } });
const regions = core("currencyData").currencyData.region;
const CURRENCIES = [...new Set(Object.values(regions).flat().flatMap(e => Object.keys(e).filter(c => !e[c]._to)).concat("ANG BGN CUC HRK SLL SVC XDR XSU ZWL".split(" ")))].sort();
const USED = new Set(Object.values(zoneInfo).flat().map(l => l.usesMetazone._mzone));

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
    const gregorian = main;
    dates(get("dates-full", "ca-gregorian", "dates", "calendars", "gregorian"), "");
    const others = new Map(); CALENDARS.forEach(([name, folder]) => dates(get(folder, "ca-" + name, "dates", "calendars", name), name + "."));
    function dates(g, cal) {
        if (!g.months) throw new Error("no calendar " + cal + " in " + tag);
        const main = cal ? others : gregorian;
        const day = ["sun", "mon", "tue", "wed", "thu", "fri", "sat"];
        for (const [name, o, keys] of [["month", g.months, Object.keys(g.months.format.wide)], ["day", g.days, day], ["period", g.dayPeriods, PERIODS]]) for (const w in WIDTHS) {
            const f = o.format[WIDTHS[w]], s = o["stand-alone"][WIDTHS[w]];
            if (!f) continue;
            put(main, cal + name + "." + w, keys.map(k => f[k])); if (keys.some(k => s[k] !== f[k])) put(main, cal + name + ".alone." + w, keys.map(k => s[k]));
        }
        for (const [w, k] of [["w", "eraNames"], ["a", "eraAbbr"], ["n", "eraNarrow"]]) if (g.eras) {
            const list = []; for (const e in g.eras[k]) if (!e.includes("alt")) list[e] = g.eras[k][e];
            if (cal == "japanese.") put(main, cal + "past." + w, list.splice(0, 232)); // before 1868
            put(main, cal + "era." + w, Array.from(list));
        }
        // the names of the 60 years, and what a month is called that comes twice in a year
        if (g.cyclicNameSets) put(main, cal + "years", Object.values(g.cyclicNameSets.years.format.abbreviated));
        if (g.monthPatterns) { const m = g.monthPatterns; put(main, cal + "again", [m.numeric.all.leap, ...["format", "stand-alone"].flatMap(k => ["wide", "abbreviated", "narrow"].map(w => m[k][w].leap))]); }
        const four = o => ["full", "long", "medium", "short"].map(k => typeof o[k] == "string" ? o[k] : o[k]._value + "|" + o[k]._numbers);
        put(main, cal + "date", four(g.dateFormats)); put(main, cal + "time", four(g.timeFormats));
        put(main, cal + "join", four(g.dateTimeFormats));
        // ICU puts date and time together as in our calendar, whatever calendar it is; four languages have a way of their own
        if (!cal) put(main, "at", four(g["dateTimeFormats-atTime"].standard));
        else if (cal == "generic." && /^(kk|lv|pa|pl)(-|$)/.test(tag)) put(main, cal + "at", four(g.dateTimeFormats));
        const av = g.dateTimeFormats.availableFormats; put(main, cal + "some", Object.keys(av).filter(k => !k.includes("count") && !k.includes("alt")).sort().flatMap(k => [k, av[k]]));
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
    return [main, names, others];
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
    if (tag == "zh-MY") return "zh"; // as in ICU, which knows only "zh-Hans-MY"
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
const sections = {}, known = {};
const steps = s => s ? 1 + steps(up(s)) : 0;
const orders = {}, root = facts("und"), taken = new Map();
for (const lang of LANGUAGES) {
    const need = new Set();
    for (const t of TAGS) if (t.split("-")[0] == lang) for (let s = section(t); s && !need.has(s); s = up(s)) need.add(s);
    orders[lang] = [...need].sort((a, b) => steps(a) - steps(b) || (a < b ? -1 : 1));
    for (const s of orders[lang]) { known[s] = facts(s); [0, 2].forEach(i => ordered(known[s][i], (up(s) ? known[up(s)] : root)[i])); sections[s] = up(s); }
    for (const s of orders[lang]) if (known[up(s)]) joins(known[s][0], known[up(s)][0]);
    for (const s of [...orders[lang]].reverse()) [0, 2].forEach(i => halves(known[s][i], known[up(s)] ? known[up(s)][i] : new Map()));
    for (const s of orders[lang]) [0, 2].forEach(i => halved(known[s][i], known[up(s)] ? known[up(s)][i] : new Map()));
    for (const s of orders[lang]) known[s][3] = CALENDARS.map(([cal]) => [cal + ".time", times(s, cal)]);
    for (const s of orders[lang]) for (const [k, v] of known[s].pop()) { known[s][2].set(k, v); known[s][2].delete(k.replace(".time", ".join")); }
    for (const s of orders[lang]) known[s][2] = differ(known[s][0], known[s][2]);
}

// Of two patterns that suit equally well the first one is taken, and ICU has those first that a language says
// itself, then those of the one above it, and at last those that all have.
function ordered(map, above) {
    for (const [k, v] of map) if (/(^|\.)some$/.test(k)) {
        const own = twos(v), theirs = above.has(k) ? twos(above.get(k)) : new Map(), first = [...own].filter(([a, b]) => theirs.get(a) !== b);
        map.set(k, [...first, ...[...theirs].filter(([a, b]) => own.get(a) === b)].flat().join("\t"));
    }
}
// Where a language says only how to put date and time together, and not how with "at", the packages take the one for the
// other. ICU goes on to the language above it: the French of Mali.
function joins(map, above) {
    const [at, join, theirs, usual] = [[map, "at"], [map, "join"], [above, "at"], [above, "join"]].map(([m, k]) => m.get(k).split("\t"));
    map.set("at", at.map((x, i) => x == join[i] && join[i] != usual[i] ? theirs[i] : x).join("\t"));
}

// Where two times are on both sides of noon a language can have a pattern with "AM" and one with "in the morning".
// ICU takes the one that is told first, by the language itself and then by those above it, and "B" goes before "a".
// First is found who takes which (it needs all of them as they are), and then the other one is left out.
function halves(map, above) {
    for (const [k, v] of map) if (/(^|\.)span\./.test(k)) {
        const own = twos(v), theirs = twos(above.get(k) || "");
        if (own.has("a") && own.has("B")) { const a = own.get("a") !== theirs.get("a"), b = own.get("B") !== theirs.get("B"); (taken.get(map) || taken.set(map, new Map()).get(map)).set(k, b ? "B" : a ? "a" : ""); }
    }
}
function halved(map, above) {
    for (const [k, mine] of taken.get(map) || []) {
        const which = mine || (taken.get(above) || new Map()).get(k) || "B", own = twos(map.get(k));
        taken.get(map).set(k, which); own.delete(which == "a" ? "B" : "a"); map.set(k, [...own].flat().join("\t"));
    }
}
function twos(v) { const l = v.split("\t"), o = new Map(); for (let i = 0; i < l.length; i += 2) o.set(l[i], l[i + 1]); return o; }

// How a part of a language writes the time beside the dates of another calendar. ICU keeps the patterns for dates and
// times of a calendar together, so they are those of the part that the dates come from: with the Chinese
// calendar "02:36" in Canada as in France, and not "02 h 36".
function times(s, cal) {
    const here = known[s] || root, above = s && (known[up(s)] || root), dates = f => f[2].get(cal + ".date") + f[2].get(cal + ".join");
    return above && dates(here) === dates(above) ? times(up(s), cal) : here[0].get("time");
}

// Of what a language says about the other calendars, that which is not as in the calendar that
// know.omg asks next.
function differ(ours, others) {
    const own = new Map(), as = k => ours.get(k) || ours.get(k.replace(".alone", ""));
    for (const [cal] of CALENDARS) for (const [k, v] of others) {
        if (!k.startsWith(cal + ".")) continue;
        const key = k.slice(cal.length + 1), next = cal in NEXT ? NEXT[cal] : /^(month|day|period)/.test(key) ? "" : cal == "chinese" ? "none" : "generic";
        const theirs = next ? others.get(next + "." + key) : as(key);
        if (key == "some" && next && theirs) {
            const more = twos(v), less = twos(theirs);
            for (const x of less.keys()) if (!more.has(x)) throw new Error("no " + x + " in " + cal);
            const list = [...more].filter(([a, b]) => less.get(a) != b).flat(); if (list.length) own.set(k, list.join("\t"));
        } else if (v !== theirs) own.set(k, v);
    }
    for (const k of ours.keys()) if (/^span\./.test(k) && !others.has("generic." + k)) own.set("generic." + k, "-"); // not in the others
    return own;
}

// What most languages say of the other calendars.
const common = new Map();
{
    const said = {}; for (const l in orders) for (const [k, v] of known[orders[l][0]][2]) { const o = said[k] = said[k] || {}; o[v] = (o[v] || 0) + 1; }
    for (const k in said) { const o = said[k], best = Object.keys(o).sort((a, b) => o[b] - o[a])[0], none = LANGUAGES.length - Object.values(o).reduce((a, b) => a + b); if (o[best] > 1 && o[best] >= none) common.set(k, best); }
}
for (const lang of LANGUAGES) {
    const out = [[], [], []];
    for (const s of orders[lang]) {
        const above = known[up(s)];
        known[s].forEach((map, i) => {
            const over = above ? above[i] : i == 2 ? common : null;
            const own = new Map([...map].filter(([k, v]) => !over || over.get(k) !== v));
            if (over) for (const k of over.keys()) if (!map.has(k)) own.set(k, "");
            out[i].push("= " + s + "\t" + up(s) + (own.size ? "\n" + text(own) : ""));
        });
    }
    ["", "+", "*"].forEach((x, i) => texts[lang + x] = out[i].join("\n"));
}
for (const k in ISO) common.set("iso8601." + k, ISO[k].replace(/\|/g, "\t"));
texts.others = text(common);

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
const parts = core("dayPeriods").dayPeriodRuleSet; for (const l in parts) if (LANGUAGES.includes(l) || TAGS.includes(l)) put("periods." + l, Object.entries(parts[l]).map(([k, v]) => k + " " + (v._at || v._from + " " + v._before)).join("\t"));
put("eras.japanese", ...Object.values(core("calendarData").calendarData.japanese.eras).map(e => { const [y, m, d] = e._start.split("-").map(Number); return y * 10000 + m * 100 + d; }));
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
    const list = names.split(" "), id = list[0], country = zones[t]._region || (id.startsWith("Etc/") || !id.includes("/") ? "" : t.slice(0, 2).toUpperCase());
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
