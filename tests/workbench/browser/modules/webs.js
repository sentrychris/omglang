// webs.js SEED COUNT > page: random webs of modules in one page, named by import maps
const fs=require('fs'),cp=require('child_process');const [,,seed,n]=process.argv;cp.execFileSync('node',['tool/gen.js',seed,n,'/tmp/w/mod/webs']);
const out=[];for(let g=0;g<+n;g++){const d='/tmp/w/mod/webs/g'+g,m={};for(const f of fs.readdirSync(d)){let t=fs.readFileSync(d+'/'+f,'utf8').replace(/'\.\/m(\d+)\.js'/g,"'$1'");
 t=t.replace(/setTimeout\(\(\)=>import\('(\d+)'\)\.then\(m=>log\('(\d+) got \d+',show\(m\)\),e=>log\('(\d+) no \d+',e\.name,clean\(e\.message\)\)\),\d+\)/g,"later('$2','$1',()=>import('$1'))").replace(/setTimeout\(\(\)=>log\((.*?)\),130\)/g,"after(()=>log($1))").replace(/setTimeout\(\(\)=>\{(\w+)\+='!'\},100\)/g,"$1+='!'").replace(/setTimeout\(d,(\d+)\)/g,'setTimeout(d,$1)');
 m[f.slice(1,-3)]=t.replace(/;\n/g,'\n')}
 const roots=[...new Set([...fs.readFileSync('/tmp/w/mod/webs/g'+g+'.html','utf8').matchAll(/g\d+\/m(\d+)\.js/g)].map(x=>x[1]))];out.push([roots,m])}
console.log(`<!DOCTYPE html><!-- Modules that need each other, made up at random: in which order
     they run, what they see of each other, and what goes wrong. In each web
     a module names others by their number. The same in Chromium. -->
<html><body><script>
function log(...a) { console.log(a.join(" ")) }
function show(v, deep) {
  if (v && typeof v == "object" && v[Symbol.toStringTag] == "Module") {
    return deep ? "{module}" : "{" + Object.keys(v).map(k => { let x; try { x = show(v[k], 1) } catch (e) { x = e.name } return k + ":" + x }).join(",") + "}";
  }
  if (typeof v == "function") return /^class/.test(v) ? "class " + v.name + " " + v.s : "function " + v.name;
  return String(v);
}
var waiting = [], ends = [];
function later(who, which, f) { waiting.push([who, which, f]) }
function after(f) { ends.push(f) }
var WEBS = [
${out.map(([r,m])=>`[${JSON.stringify(r)}, {\n${Object.entries(m).map(([k,t])=>`${k}: ${JSON.stringify(t)}`).join(',\n')}}]`).join(',\n').replace(/<\//g,'<\\/')}
];
(async function () {
  addEventListener("unhandledrejection", e => log("unhandled", e.reason && e.reason.name));
  for (var [i, [roots, all]] of WEBS.entries()) {
    log("-- web " + i);
    var map = document.createElement("script"), names = {};
    for (var k in all) names["web" + i + "/" + k] = "data:text/javascript," + encodeURIComponent(all[k].replace(/(from |import |import\\()'(\\d+)'/g, "$1'web" + i + "/$2'"));
    map.type = "importmap"; map.text = JSON.stringify({ imports: names }); document.head.append(map);
    for (var r of roots) await import("web" + i + "/" + r).then(m => log("page got", r, show(m)), e => log("page no", r, e.name));
    while (waiting.length) { var [who, which, f] = waiting.shift(); await f().then(m => log(who, "got", which, show(m)), e => log(who, "no", which, e.name)) }
    await new Promise(d => setTimeout(d, 40)); ends.splice(0).forEach(f => f());
  }
  log("end");
})();
</script></body></html>`)
