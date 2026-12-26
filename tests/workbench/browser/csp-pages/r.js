window.got=[];
window.log=function(t){got.push("ran "+t)};
document.addEventListener("securitypolicyviolation",function(e){got.push("refused "+e.violatedDirective+" | "+e.blockedURI+" | "+(e.target.nodeName||"")+" | "+e.effectiveDirective)});
window.addEventListener("load",function(){setTimeout(go,30)});
function wait(n){return new Promise(function(d){setTimeout(d,n)})}
function say(t){got.push(t)}
function look(box){
  box.querySelectorAll(".att").forEach(function(e){say("in box "+getComputedStyle(e).marginLeft+" "+getComputedStyle(e).marginTop)});
  box.querySelectorAll(".han").forEach(function(e){e.click()});
  say("s0 in box "+getComputedStyle(document.getElementById("s0")).marginLeft);
}
async function go(){
  say("base "+document.baseURI.replace(/say.*|page.*/,""));
  say("s0 "+getComputedStyle(document.getElementById("s0")).marginLeft+" "+getComputedStyle(document.getElementById("s0")).marginRight);
  document.querySelectorAll(".att").forEach(function(e){say("att "+getComputedStyle(e).marginLeft+" "+e.style.marginLeft+" "+e.getAttribute("style"));e.style.marginTop="2px";say("then "+getComputedStyle(e).marginLeft+" "+getComputedStyle(e).marginTop)});
  document.querySelectorAll(".han").forEach(function(e){e.click()});
  var ops=JSON.parse(document.getElementById("ops").textContent);
  for (var i=0;i<ops.length;i++){ var o=ops[i],e; say("op "+i);
    try {
      if(o[0]=="eval") say("eval "+eval("1+1"));
      if(o[0]=="Function") say("Function "+new Function("return 5")());
      if(o[0]=="timer") setTimeout("log('timer')",1);
      if(o[0]=="fetch") await fetch(o[1]).then(function(r){return r.text()}).then(function(t){say("fetched "+t)});
      if(o[0]=="script"||o[0]=="inline"){ e=document.createElement("script"); if(o[2]) e.setAttribute("nonce",o[2]); if(o[0]=="script"){e.src=o[1]+"#d"+i; e.onload=function(){say("loaded")}; e.onerror=function(){say("error")}} else e.textContent=o[1]; document.body.appendChild(e); }
      if(o[0]=="attr"){ e=document.createElement("p"); e.setAttribute("style",o[1]); document.body.appendChild(e); say("attr "+getComputedStyle(e).marginLeft); }
      if(o[0]=="style"){ e=document.createElement("style"); if(o[2]) e.setAttribute("nonce",o[2]); e.textContent=o[1]; document.body.appendChild(e); say("style "+getComputedStyle(document.getElementById("s0")).marginLeft); }
      if(o[0]=="handler"){ e=document.createElement("b"); e.setAttribute("onclick",o[1]); document.body.appendChild(e); e.click(); }
      var box=document.body.appendChild(document.createElement("div"));
      if(o[0]=="inner"){ box.innerHTML=o[1]; look(box) }
      if(o[0]=="outer"){ var q=box.appendChild(document.createElement("i")); q.outerHTML=o[1]; look(box) }
      if(o[0]=="adjacent"){ box.insertAdjacentHTML("beforeend",o[1]); look(box) }
      if(o[0]=="frag"){ box.appendChild(document.createRange().createContextualFragment(o[1])); look(box) }
      if(o[0]=="parsed"){ var d=new DOMParser().parseFromString(o[1],"text/html"); Array.from(d.body.childNodes).concat(Array.from(d.head.childNodes)).forEach(function(k){box.appendChild(k)}); look(box) }
      if(o[0]=="clone"){ var t=document.createElement("div"); t.innerHTML=o[1]; box.appendChild(t.cloneNode(true)); look(box) }
      if(o[0]=="copy"){ document.querySelectorAll(".att").forEach(function(e){box.appendChild(e.cloneNode(true))}); look(box) }
      if(o[0]=="unnonce") document.querySelectorAll("style").forEach(function(e){e.removeAttribute("nonce"); say("un "+e.nonce); e.textContent+=" "});
      if(o[0]=="renonce") document.querySelectorAll("style").forEach(function(e){e.setAttribute("nonce",o[1]); say("re "+e.nonce+" "+e.getAttribute("nonce")); e.textContent+=" "});
      if(o[0]=="blank"){ e=document.body.appendChild(document.createElement("script")); if(o[2]) e.nonce=o[2]; e.textContent=o[1]; }
      if(o[0]=="plain"){ box.innerHTML=o[1]; look(box); box.querySelectorAll("script").forEach(function(e){var c=e.cloneNode(true); c.type=""; e.replaceWith(c)}); }
      if(o[0]=="latemeta"){ e=document.head.appendChild(document.createElement("meta")); e.content=o[1]; e.httpEquiv="content-security-policy"; }
      if(o[0]=="nonces") document.querySelectorAll("script,style,link").forEach(function(e){say("nonce "+e.tagName+" "+e.nonce+" "+e.getAttribute("nonce")+" "+e.matches("[nonce=abc]"))});
      if(o[0]=="meta"){ e=document.createElement("meta"); e.httpEquiv="Content-Security-Policy"; e.content=o[1]; document.head.appendChild(e); }
    } catch(x) { say(o[0]+" "+x.name) }
    await wait(60);
  }
  await wait(300);
  console.log("GOT "+JSON.stringify(got.sort())); console.log("DONE");
}
