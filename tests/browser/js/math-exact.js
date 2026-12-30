// Powers, hyperbolic functions near 0 and far out, and what counts as space around a number
const F=['acosh','asinh','atanh','log1p','expm1','sinh','cosh','tanh','exp','log'];
const V=[0,-0,1,-1,.5,-.5,1e-8,-1e-8,1e-300,1e-5,.001,.1,.9,1.0001,1.5,2,3,10,-10,19,21,100,-100,700,750,1e10,1e300,Infinity,-Infinity,NaN];
for(const f of F)for(const v of V){const x=Math[f](v);console.log(f,Object.is(v,-0)?'-0':v,Object.is(x,-0)?'-0':Number.isFinite(x)&&x?+x.toPrecision(13):x)}
for(const [a,b] of [[-Infinity,.5],[-Infinity,3],[-Infinity,-3],[-Infinity,-2],[-Infinity,2],[-0,-3],[-0,-2],[-0,3],[0,-3],[-8,1/3],[-2,3],[-2,-3],[2,Infinity],[-2,Infinity],[.5,-Infinity],[-1,Infinity],[NaN,0]]){const x=a**b;console.log('pow',a,b,Object.is(x,-0)?'-0':x,Math.pow(a,b)===x||x!==x)}
console.log(Math.hypot(NaN,Infinity),Math.hypot(-Infinity),Math.hypot(1,NaN),Math.hypot());
for(const s of ['\u00a012\ufeff','\u180e1','\u20281\u2029','\u3000 -5.5e3\u2003','é','1é','é1','\u00a0','\u00a0\u00a0','1\u00a02',' \u00a0 7 \u00a0 ','','  ','\n\t8\r'])console.log(JSON.stringify(s),Number(s),+s,parseFloat(s),parseInt(s),s*1,isNaN(s));
