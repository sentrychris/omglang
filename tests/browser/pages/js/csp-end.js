// The page that csp.html leads to. Its rules came in two headers, and in a
// <meta> that a script wrote into its head; those in its body do not count.
var OWN = "http://www.example.com", refused = [], me = document.currentScript, p = document.getElementById("p");
document.addEventListener("securitypolicyviolation", function (e) {
  refused.push(e.effectiveDirective + " " + e.blockedURI.replace(/\?.*/, "") + " " + e.originalPolicy.split(";").length);
});
function js(what) { return OWN + "/say/" + what + "?h=Content-Type:%20text/javascript&b=" + encodeURIComponent("console.log('" + what + "')"); }
function tag(what) { return "<script src=\"" + js(what) + "\"><\/script><script>console.log('" + what + " inline')<\/script>"; }
function wait() { return new Promise(function (done) { setTimeout(done, 100); }); }
document.write(tag("written"));
console.log("nonce | " + me.nonce + " | " + me.getAttribute("nonce") + " | " + document.querySelectorAll("script[nonce=n1]").length);
window.addEventListener("load", async function () {
  await wait();
  await fetch("/heard");
  console.log("while it loads | " + refused.sort().join(", "));
  refused = [];
  // scripts in text never run, whatever the rules say
  var box = document.createElement("div");
  document.body.appendChild(box);
  box.innerHTML = tag("inner");
  box.insertAdjacentHTML("beforeend", tag("adjacent"));
  box.appendChild(box.firstChild.cloneNode(true));
  box.appendChild(new DOMParser().parseFromString("<p>" + tag("parsed"), "text/html").querySelector("script"));
  await wait();
  console.log("text | " + refused.sort().join(", "));
  refused = [];
  var made = document.createElement("script");
  made.src = js("made");
  box.appendChild(made);
  await wait();
  box.appendChild(document.createRange().createContextualFragment(tag("fragment")));
  await wait();
  console.log("made by scripts | " + refused.sort().join(", "));
  refused = [];
  // a copy has the styles that scripts have set
  p.style.marginLeft = "12px";
  var copy = document.body.appendChild(p.cloneNode(true));
  console.log("copy | " + getComputedStyle(copy).marginLeft + " | " + copy.style.marginLeft);
  refused = [];
  // a nonce goes with its attribute
  var style = document.createElement("style");
  function top(text) { style.textContent = "#p{margin-top:" + text + "}"; return getComputedStyle(p).marginTop; }
  style.setAttribute("nonce", "s1");
  document.head.appendChild(style);
  var tops = [style.nonce, style.getAttribute("nonce"), top("3px")];
  style.removeAttribute("nonce");
  tops.push(style.nonce, top("4px"));
  style.setAttribute("nonce", "a!");
  tops.push(style.nonce, top("5px"));
  await wait();
  console.log("nonces | " + tops.join(" | ") + " | " + Array.from(new Set(refused)).join(", "));
  refused = [];
  // rules that a script adds count from then on
  await fetch(OWN + "/say/before");
  var meta = document.head.appendChild(document.createElement("meta"));
  meta.httpEquiv = "Content-Security-Policy";
  meta.content = "connect-src " + OWN + "/heard";
  await fetch(OWN + "/say/after").catch(function (e) { console.log("after | " + e.name); });
  document.querySelector("button").click();
  await wait();
  document.body.appendChild(document.createElement("img")).src = "/say/picture";
  await wait();
  console.log("at last | " + refused.sort().join(", "));
  console.log((await (await fetch("/heard")).text()).replace(/\?.*/gm, "").replace(/^/gm, "> "));
  console.log("end");
});
