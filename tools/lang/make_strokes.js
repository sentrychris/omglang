// tools/lang/make_strokes.js
//
// Writes data/zh-Hant.strokes, the order in which names are sorted in Taiwan
// and Hong Kong: by the number of strokes that a sign is written with, and
// among those with the same number by what they are made of. order.omg reads
// it. Unicode's CLDR has this order as the collation "stroke"; node knows it:
//
//     node tools/lang/make_strokes.js > tools/lang/data/zh-Hant.strokes
//
// (The numbers of strokes in Unihan are those of mainland China, where the
// grass above 花 has three and not four.)

const signs = [];
for (let cp = 0x4E00; cp <= 0x9FFF; cp++) signs.push(String.fromCodePoint(cp));
signs.sort(new Intl.Collator('zh-Hant', {collation: 'stroke'}).compare);
for (let i = 0; i < signs.length; i += 64) console.log(signs.slice(i, i + 64).join(''));
