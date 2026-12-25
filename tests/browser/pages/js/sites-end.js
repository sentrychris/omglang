// The page that the form of sites.html leads to, by way of another site.
// It sends a form as well, which leads to itself.
var OWN = "http://www.example.com";
(async function () {
  console.log("there | " + location.pathname + " | " + document.referrer);
  console.log("cookies | " + document.cookie.split("; ").sort().join("; "));
  console.log((await (await fetch(OWN + "/heard")).text()).replace(/^/gm, "> "));
  if (sessionStorage.sent) return console.log("end");
  sessionStorage.sent = 1;
  location.href = "file:///etc/hostname";
  setTimeout(function () {
    console.log("still | " + location.host + " | " + document.referrer);
    // without an action it goes to its page, and not to where <base> points
    document.body.innerHTML = "<base href='http://other.example.org/base/'><form method='post'><input name='secret' value='1'><button>Go</button></form>";
    document.querySelector("button").click();
  }, 300);
})();
