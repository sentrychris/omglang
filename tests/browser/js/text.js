// Functions and classes as text: what was written, byte for byte.
const L = (...a) => console.log(a.join(' '));

function  a ( x,y ) { /* c */ return x }
var o={m(a){return 1},get g(){return 2},set  g(v){},async *ag(){},'s t'(){},[1+1](){},async am ( ) {},f:function(){},k:async x=>x, z:async(a,b)=>{ },w:x => ({a:x}) , *gen(){}};
for(const k in o){const d=Object.getOwnPropertyDescriptor(o,k);L(k,'|',(d.value||d.get)+'','|',d.set||'')}
class  A extends Object { constructor(){super()} static s(){} #p=1; static async *t(){} get q(){return 1} }
class B{}
L(A);L(B);L(A.s);L(A.t);L(Object.getOwnPropertyDescriptor(A.prototype,'q').get);L(class{a=1});L((class N{}));L(new Function('a','b','return a'));L(new Function);L(Math.max);L(a);L(a.bind(1));L((()=>1));L(async function(){});L(function*x(){});L(Object);L(eval('(function e(){ /*e*/ })'));L((x=>x+1).toString().length);L(Function.prototype);
L((a,b)=>[a,
b]);L(`${()=>`${1}`}`);L(x=>/}/.test(x));L(x=>async);var q=x=>async
L(q);
