// node dates.js SEED N: a script that reads N random texts as dates. For run.sh
let s = +process.argv[2]; const N = +process.argv[3];
function r() { s = (Math.imul(s, 1103515245) + 12345) >>> 0; return (s >>> 8) / 16777216; }
const ri = n => Math.floor(r() * n), pick = a => a[ri(a.length)], two = n => String(n).padStart(2, '0');
const months = ['Jan', 'january', 'FEB', 'Mar', 'marching', 'Apr', 'May', 'june', 'Jul', 'Aug.', 'Sept', 'Oct', 'nov', 'December', 'ja'];
const zone = () => pick(['', '', ' Z', 'Z', ' GMT', ' UTC', ' GMT+0200', ' GMT-3', ' +0130', '+01:30', ' -05:00', ' EST', ' pdt', ' UT', ' CEST', ' GMT+01:00 (Central)', ' (x)', ' +2', ' -12345']);
const time = () => pick([() => `${two(ri(26))}:${two(ri(62))}`, () => `${ri(26)}:${ri(62)}:${ri(62)}`, () => `${ri(14)}:${two(ri(60))}${pick([' ', ''])}${pick(['am', 'PM', 'pm', 'a.m.', 'xm'])}`, () => `${two(ri(24))}:${two(ri(60))}:${two(ri(60))}.${ri(10 ** (1 + ri(5)))}`, () => `${ri(24)}h`, () => `${ri(13)}::${ri(60)}`, () => `${ri(24)}.${ri(60)}`])();
const year = () => pick(['2024', '1999', '99', '7', '49', '50', '0', '1066', '12024', '024', '0000', '-5']);
const day = () => String(pick([1, 5, 12, 13, 29, 31, 32, 0]));
const iso = () => pick(['', '', '', '+01', '-00', '-', '+00']) + pick(['2024', '1970', '0099', '0000', '9999', '202', '20244']) + pick(['', '-02', '-13', '-2', '-00', '-12-31', '-02-30', '-02-5', '-06-32', '-1-1', '/3/4', '-0315']) + pick(['', '', 'T', 't', ' ']) + pick(['', '10:20', '24:00', '24:01', '10:20:30', '10:20:30.5', '10:20:30.123456', '10:60', '1:20', '10:20:30,5', '10', '23:59:60', '24:00:00.000']) + pick(['', '', 'Z', 'z', '+01:00', '-0130', '+24:00', '+1', ' GMT', 'x', ' ']);
const forms = [iso, iso, iso,
  () => `${pick(['Tue, ', 'Monday ', '', 'the ', 'x1 '])}${day()}${pick([' ', '-', ' of ', '. '])}${pick(months)}${pick([' ', '-', ', ', ''])}${year()}${pick([' ', ', ', ''])}${r() < .6 ? time() : ''}${zone()}`,
  () => `${pick(['Tue ', '', 'Tue, '])}${pick(months)}${pick([' ', '-', ''])}${day()}${pick([' ', ', ', 'th ', ' '])}${year()} ${r() < .6 ? time() : ''}${zone()}`,
  () => `${pick([ri(14), two(ri(14))])}${pick(['/', '-', '.', ' '])}${day()}${pick(['/', '-', '.', ' ', ''])}${year()}${pick([' ', 'T', ''])}${r() < .5 ? time() : ''}${zone()}`,
  () => `${year()}${pick(['/', ' ', '-'])}${ri(14)}${pick(['/', ' ', '-'])}${day()} ${r() < .5 ? time() : ''}${zone()}`,
  () => `${time()} ${pick(months)} ${day()}${pick([' ', ', '])}${year()}`, () => `${pick(months)} ${year()}`, () => `${day()}`, () => `${year()}${zone()}`, () => `${time()}${zone()}`,
  () => pick(['', ' ', 'today', '2024-W10', '20240305', '1709634030000', '(2024) 5 Mar 2023', 'Mar 5 2024 (10:00) 11:00', '5 5 5 5', '2024-03-05T10:20:30+01:00[Europe/Paris]', '\\u20282024-03-05', '5\\u202fMar\\u00a02024', 'März 5 2024', 'Mar 5 2024 10:00:00 am', '1/2/3 4:5:6.7', '2024-03-05 10:20:30Z', 'T10:20', '99999999999 1 1', '275760-09-13', 'Sat Sep 13 275760 00:00:00 GMT+0000', 'Sat Sep 14 275760 GMT', '-000000-01-01', '-000000', '+000000', '+002024-05', ':5 1 1', '5: 1 1 2000', '5 Mar 2024 10:20\\nGMT', '5\\nMar 2024 10:20', '5\\tMar\\t2024 10:20\\tGMT', '\\ufeff5 Mar 2024'])];
const a = []; for (let i = 0; i < N; i++) a.push(pick(forms)());
console.log('const A = [' + a.map(x => '"' + x + '"').join(',') + '];');
console.log(`A.forEach(x => { const d = new Date(x); console.log(JSON.stringify(x), +d, String(d)); });`);
