// JSON.parse() and what it says of a text that is none. JSON3, which old bundles bring along, looks
// whether "01" and "1." are refused, and else puts its own parser in place, which does not work (figma.com).
const o3=JSON.stringify, f3=JSON.parse;const t=(n,f)=>{try{console.log(n,String(f()))}catch(e){console.log(n,'ERR',e.name,e.message)}};
const p2=undefined,h=Object.prototype.toString;const s2=function(){return 1};s2.toJSON=s2;
t(1,()=>o3(0));t(2,()=>o3(new Number()));t(3,()=>o3(new String()));t(4,()=>o3(h));t(5,()=>o3());t(6,()=>o3(s2));t(7,()=>o3([s2]));t(8,()=>o3([p2,h,null]));
t(9,()=>o3({a:[s2,true,false,null,"\0\b\n\f\r\t"]}));t(10,()=>o3(null,s2));t(11,()=>o3([1,2],null,1));
t(12,()=>f3("0"));t(13,()=>f3(false));t(14,()=>f3('"\t"'));t(15,()=>f3('01'));t(16,()=>f3('1.'));t(17,()=>JSON.stringify(f3('{"a":[1,true,false,null,"\\u0000\\b\\n\\f\\r\\t"]}')));
for(const x of [-864e13,864e13,-621987552e5,-1])t('d'+x,()=>o3(new Date(x)));
t('g',()=>{const g=new Date(-3509827334573292);return [g.getUTCFullYear(),g.getUTCMonth(),g.getUTCDate(),g.getUTCHours(),g.getUTCMinutes(),g.getUTCSeconds(),g.getUTCMilliseconds()]});
for(const s of ['','{','{"a"','{"a":1,}','[1,]','[1 2]','nul','tru','"\\x"','"\\u12"','-','- 1','+1','.5','1e','1e+','0x1','\u00a01','{"a":1}x','"abc','"a\nb"','{a:1}',"'a'",'[','[1','{"a":1','"\\','1 1','\ufeff1','{"__proto__":1}','undefined','NaN','[,1]','{,}','{"a":1,"a":2}','-0','1E5','"\\ud83d\\ude00"','\t\n\r 1 \t','"\u2028"','{"a":{"b":[1,{"c":}]}}','[1,\n2,\n3,\n,]','a'.repeat(50)])t(JSON.stringify(s).slice(0,40),()=>JSON.stringify(JSON.parse(s)));
for (const s of ["1".repeat(30), "-" + "9".repeat(17), "123456789012345", "9007199254740993", "1e400", "-1.5e-7", "[1,2,x4567890123456789012345]", "éüß𝒳 []"]) t(s, () => JSON.stringify(JSON.parse(s)))
