import base64
d=lambda k:'data:font/ttf;base64,'+base64.b64encode(open(f'/tmp/w/ft/f/{k}.ttf','rb').read()).decode()
print('''<!DOCTYPE html><meta charset=utf-8><style>
@font-face{font-family:A;src:url(W5)}
@font-face{font-family:B;src:url(W8);unicode-range:U+61}
@font-face{font-family:B;src:url(GREEK);unicode-range:U+370-3ff}
@font-face{font-family:C;src:url(W9);unicode-range:U+61}
@font-face{font-family:D;src:url(W10)}
span{font-size:20px}
</style><p><span id=a style="font-family:A">aaaa</span> <span id=b style="font-family:B,monospace">ααα</span><p id=t>
<p style="font-family:D"></p><p><span id=u style="font-family:NoSuch">aaaa</span><span id=v style="font-family:serif">aaaa</span><span style="font-family:sans-serif">aaaa</span><span style="font-family:cursive">aaaa</span><span style="font-family:fantasy">aaaa</span><span style="font-family:system-ui">aaaa</span><span style="font-family:NoSuch,sans-serif">aaaa</span>
<script>
var L=x=>console.log(x), w=()=>[...document.querySelectorAll("span")].map(s=>s.offsetWidth).join();
L("at once "+w()); L("states "+[...document.fonts].map(f=>f.family+" "+f.status).join());
L(document.fonts.status);
var s=document.createElement("span");s.style.fontFamily="C, monospace"; s.textContent="ααα"; document.body.append(s); s.offsetWidth;
L("states "+[...document.fonts].map(f=>f.family+" "+f.status).join());
document.fonts.ready.then(()=>{L("ready "+w()); L("states "+[...document.fonts].map(f=>f.family+" "+f.status).join());
var o=document.querySelector("#t"); 
for (const v of ["oblique","oblique 10deg","oblique 14deg","oblique 0deg","italic","oblique 0.2rad","oblique -10deg","normal","oblique calc(5deg + 5deg)"]) { o.style.fontStyle="normal"; o.style.fontStyle=v; L(v+" | "+o.style.fontStyle+" | "+getComputedStyle(o).fontStyle+" | "+getComputedStyle(o).font); }
o.style.fontStyle="";
for (const v of ["condensed","62.5%","normal","70%","ultra-expanded","calc(50% + 10%)"]) { o.style.fontStretch=""; o.style.fontStretch=v; L(v+" | "+o.style.fontStretch+" | "+getComputedStyle(o).fontStretch+" | "+getComputedStyle(o).font); }
o.style.fontStretch="";
for (const [p,vs] of [["font-variation-settings",["normal",'"wght" 100',"'wdth' 5, 'wght' 3","'wght' 1, 'wght' 2","'abc' 1"]],["font-synthesis",["none","weight","style weight","small-caps","weight style small-caps","position"]],["font-synthesis-weight",["none","auto"]],["font-synthesis-style",["none","auto","oblique-only"]],["font-optical-sizing",["none","auto"]]])
 for (const v of vs) { o.style.cssText=""; o.style.setProperty(p,v); L(p+": "+v+" | "+o.style.cssText+" | "+getComputedStyle(o)[p]); }
});
</script>'''.replace('W5',d('w5')).replace('W8',d('w8')).replace('GREEK',d('greek')).replace('W9',d('w9')).replace('W10',d('w10')))
