// Going back, going to a place in the page, pushState and loading again:
// what the servers hear then. Run by /say of tests/browser/server.omg on
// two sites, one step after the other. Chromium prints the same except
// for one cookie: when a page that another site led to is gone back to, it
// sends the "strict" one, and this browser does not.
var OWN = "http://www.example.com", OTHER = "http://other.example.org";
function step(host, n) { return host + "/say/" + n + "?h=Content-Type:%20text/html&h=Cache-Control:%20no-store&b=" + encodeURIComponent("<script src='" + OWN + "/page/back.js'><\/script>"); }
function soon(f) { setTimeout(f, 50); }
(async function () {
  var n = location.pathname.slice(-1), seen = sessionStorage.seen || 0;
  if (n == 1) {
    document.cookie = "strict=1; path=/; samesite=strict";
    document.cookie = "lax=1; path=/; samesite=lax";
    soon(function () { location.href = step(OTHER, 2); });
  } else if (n == 2) {
    soon(function () { location.href = step(OWN, 3); });
  } else if (n == 3 && !seen) {
    sessionStorage.seen = 1;
    location.hash = "part";
    soon(function () { location.href = step(OWN, 4); });
  } else if (n == 4 && seen == 1) {
    sessionStorage.seen = 2;
    soon(function () { history.back(); });
  } else {
    console.log("back | " + location.pathname + location.hash);
    console.log((await (await fetch(OWN + "/heard")).text()).replace(/^/gm, "> "));
    if (n == 5) { history.pushState(1, "", "/elsewhere"); location.replace(OWN + "/page/end.html"); }
    else { history.pushState(1, "", step(OWN, 5)); location.reload(); }
  }
})();
