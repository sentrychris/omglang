#!/bin/bash
# case.sh FILE.js N ENGINE: one case of a programs script, with its text
cd /tmp/w/je
node -e '
const l=require("fs").readFileSync(process.argv[1],"utf8").split("\n"); const h=l.slice(0,l.findIndex(x=>x.startsWith("Q.push("))); const x=l.find(x=>x.startsWith("Q.push(["+process.argv[2]+",")); require("fs").writeFileSync("c.js",h.join("\n")+"\n"+x+"\n"+l.at(-2)); const m=eval(x.replace("Q.push(","(").replace(/;$/,"")); console.log("=====",m[1],m[2]); console.log(m[3].split("if (++steps > 3000) throw \"steps\"; ").join("").slice(0,2500));' $1 $2
node -e 'process.on("unhandledRejection",()=>{});require("vm").runInThisContext(require("fs").readFileSync("c.js","utf8"))' > a.txt 2>&1; $3 c.js > b.txt 2>&1; diff a.txt b.txt | head -12 | cut -c1-200
