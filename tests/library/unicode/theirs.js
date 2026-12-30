// What node says about characters and texts, for unicode.sh: "node theirs.js letters" about
// every character, "node theirs.js texts SEED MANY" about texts made at random.
"use strict";
const out = [];
const hex = s => Array.from(s, c => c.codePointAt(0).toString(16)).join(" ");

function letters() {
    const names = ["Lu", "Ll", "Lt", "Lm", "Lo", "Mn", "Mc", "Me", "Nd", "Nl", "No", "Pc", "Pd", "Ps", "Pe", "Pi", "Pf", "Po",
        "Sm", "Sc", "Sk", "So", "Zs", "Zl", "Zp", "Cc", "Cf", "Co", "Cn"];
    const tests = names.map(n => [n, new RegExp(`^\\p{${n}}$`, "u")]);
    const also = [["upper", /^\p{Uppercase}$/u], ["lower", /^\p{Lowercase}$/u], ["space", /^\p{White_Space}$/u]];
    let last = "";
    for (let c = 0; c < 0x110000; c++) {
        if (c >= 0xd800 && c < 0xe000) continue;
        const s = String.fromCodePoint(c);
        if (s.toUpperCase() !== s) out.push(`upper ${hex(s)}: ${hex(s.toUpperCase())}`);
        if (s.toLowerCase() !== s) out.push(`lower ${hex(s)}: ${hex(s.toLowerCase())}`);
        const kind = tests.find(t => t[1].test(s))[0] + also.map(t => t[1].test(s) ? " " + t[0] : "").join("");
        if (kind !== last) out.push(`kind ${hex(s)}: ${kind}`);
        last = kind;
    }
}

function texts(seed, many) {
    const random = n => {
        seed = (Math.imul(seed, 1664525) + 1013904223) >>> 0;
        return Math.floor(seed / 4294967296 * n);
    };
    const pools = [
        Array.from("abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ"), Array.from(" -'.,:;_/()!?\"·@#$%&*+=<>~^`|"), Array.from("0123456789"),
        Array.from("éèêëàâäçñöüßøåæœÉÈÊËÀÂÄÇÑÖÜẞØÅÆŒłŁđĐơưạảấầẩẫậıİǆǅǄŉﬁﬃſΐΰևǰẖ"), Array.from("αβγδεσςτάέήίόύώΑΒΓΔΕΣΤΆΈΉΊΌΎΏᾳᾼῆῇὈδυσσεύς"),
        Array.from("абвгдеёжийклмнАБВГДЕЁЖИЙіїґ"), Array.from("אבגדשׁשּוֹ"), Array.from("ابتثجحخدأإآؤئىيةلا٠١٢"), Array.from("한국어가각힣ᄀ까ᅢᆨᆩᄒ"),
        Array.from("कखगघतनपयरलवशषसहक्षि्ािीु़ंः"), Array.from("กขคงเแโใไาิีุู่้"), Array.from("ཀཁགངྲླཱཱིྀྀུ"), Array.from("日々かなカナがガﾊﾟ゛゜"),
        Array.from("👨👩👧👦👍🏽🏻❤\uFE0F\u200D\u200D🇩🇪🇫🇷☝🏳🌈©1\u20E3"), Array.from("\u0301\u0300\u0302\u0308\u0327\u0328\u0323\u0331\u0338\u0345\u0307\u030A\u031B\u0334\u05B0\u064B\u3099\u093C"),
        Array.from("①②½Ⅷⅷ㎏㌀ﷺ⁵₂ＡａＺｚ"), Array.from("\u0000\t\r\n\u00AD\u200B\u2028\uFEFF\u0600\u070F"),
        Array.from("LlĿŀ··ㄱ"), Array.from("ൺൻഎെേൊോൌ"), Array.from("\u0DD9\u0DCF\u0DCA\u0DDC\u0DDD\u0DDA\u1611E\u16D63\u16D67\u1138B\u113C2".replace(/\u1611E/, "\u{1611E}\u{1611F}\u{16129}"))
    ];
    // Chinese characters are in another order in node, so there is one alone: by radicals and
    // strokes, and here by their numbers, as in the files of Unicode.
    const other = /[\p{Cn}\p{Unified_Ideograph}]/u;
    const one = () => {
        if (random(25) === 0) {
            for (;;) {
                const c = random(random(3) === 0 ? 0x323b0 : 0x3000);
                if ((c < 0xd800 || c > 0xdfff) && !other.test(String.fromCodePoint(c).normalize("NFD"))) return String.fromCodePoint(c);
            }
        }
        const pool = pools[random(pools.length)];
        return pool[random(pool.length)];
    };
    const row = () => {
        const list = [];
        const pool = random(3) === 0 ? null : pools[random(pools.length)];
        for (let n = random(random(10) === 0 ? 60 : 9); n >= 0; n--) list.push(pool && random(3) ? pool[random(pool.length)] : one());
        return list;
    };
    const near = list => {
        list = list.slice();
        for (let n = random(3); n >= 0; n--) {
            const at = random(list.length + 1);
            const way = random(5);
            if (way === 0) list.splice(at, 1);
            else if (way === 1) list.splice(at, 0, one());
            else if (way === 2 && at < list.length) list[at] = list[at].toUpperCase();
            else if (way === 3 && at < list.length) list[at] = list[at].toLowerCase();
            else list.splice(at, 0, pools[14][random(pools[14].length)]);
        }
        return list;
    };
    const segments = new Intl.Segmenter("en", { granularity: "grapheme" });
    const words = new Intl.Segmenter("en", { granularity: "word" });
    // Of some of these scripts node knows the words, and the others it takes for letters as those of Latin.
    const lexicon = /[\p{Script=Han}\p{Script=Hiragana}\p{Script=Katakana}\p{Script=Thai}\p{Script=Lao}\p{Script=Khmer}\p{Script=Myanmar}\p{Script=Tai_Tham}\p{Script=Tai_Le}\p{Script=New_Tai_Lue}\p{Script=Tai_Viet}\p{Script=Ahom}가-힣ー゛゜ﾟ]/u;
    // The options level and punctuation of std/unicode.
    const orders = [["base", false], ["accent", false], ["variant", false], ["base", true], ["variant", true]]
        .map(([sensitivity, ignorePunctuation]) => new Intl.Collator("en", { sensitivity, ignorePunctuation }));
    for (let n = 0; n < many; n++) {
        const list = row();
        const s = list.join("");
        const t = near(list).join("");
        const sign = x => x < 0 ? "-1" : x > 0 ? "1" : "0";
        // The control, which does not count, keeps node from passing over what is the same at the
        // beginning: it forgets then that a mark stands behind punctuation and goes with it.
        out.push([hex(s), hex(t), hex(s.toUpperCase()), hex(s.toLowerCase()), hex(s.normalize("NFC")), hex(s.normalize("NFD")), hex(s.normalize("NFKC")),
            hex(s.normalize("NFKD")), Array.from(segments.segment(s), x => hex(x.segment)).join(","),
            lexicon.test(s) ? "" : Array.from(words.segment(s), x => hex(x.segment)).join(","),
            orders.map(o => sign(o.compare(s.normalize("NFD"), "\x02" + t.normalize("NFD")))).join(",")].join(";") + ";");
    }
}

if (process.argv[2] === "letters") letters();
else texts(Number(process.argv[3]), Number(process.argv[4]));
process.stdout.write(out.join("\n") + "\n");
