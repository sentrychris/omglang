// Values of all kinds, put together at random, for the pages motion-values.html, motion-sheets.html and
// motion-changes.html. The same seed gives the same ones in every browser.
let S=0;
const rnd=()=>{S=(S+0x6D2B79F5)|0;let t=Math.imul(S^S>>>15,1|S);t=t+Math.imul(t^t>>>7,61|t)^t;return ((t^t>>>14)>>>0)/4294967296};
const R=n=>Math.floor(rnd()*n),P=l=>l[R(l.length)];
const num=()=>P(['0','1','2','3','.5','-1','10','0.25','7','1.5','-2.25','100']);const pos=()=>P(['0','1','2','3','.5','10','0.25','7','1.5','100']);
const px=()=>num()+'px';const ppx=()=>pos()+'px';
const len=()=>P([px,px,px,()=>num()+'em',()=>R(100)+'%',()=>`calc(${px()} + ${R(90)}%)`,()=>'0',()=>num()+'vw'])();const plen=()=>P([ppx,ppx,()=>pos()+'em',()=>R(100)+'%',()=>`calc(${ppx()} + ${R(90)}%)`,()=>'0'])();
const flen=()=>P([px,px,()=>num()+'em',()=>'0'])();const fplen=()=>P([ppx,ppx,()=>pos()+'em',()=>'0'])();
const col=()=>P(['red','blue','green','transparent','currentcolor',`rgb(${R(256)},${R(256)},${R(256)})`,`rgba(${R(256)},${R(256)},${R(256)},${(rnd()).toFixed(2)})`,'#8040c080','white','black','hsl(120 50% 40%)','rebeccapurple']);
const ang=()=>P([R(400)-100+'deg','1turn','0.5rad','0deg','-45deg','90deg','50grad']);
const tf1=()=>P([()=>`translate(${len()},${len()})`,()=>`translateX(${len()})`,()=>`translateY(${px()})`,()=>`scale(${num()})`,()=>`scale(${pos()},${pos()})`,()=>`scaleX(${pos()})`,()=>`rotate(${ang()})`,()=>`rotate(${ang()})`,()=>`skewX(${R(60)}deg)`,()=>`skew(${R(60)}deg,${R(40)}deg)`,()=>`matrix(${1+R(3)},${R(3)},${-R(2)},${1+R(3)},${R(20)},${R(20)})`])();
const tf3=()=>P([tf1,tf1,()=>`rotateX(${ang()})`,()=>`rotateY(${ang()})`,()=>`translateZ(${px()})`,()=>`translate3d(${px()},${px()},${px()})`,()=>`scale3d(${pos()},${pos()},${pos()})`,()=>`rotate3d(${R(3)},${R(3)},${1+R(3)},${ang()})`,()=>`perspective(${50+R(500)}px)`,()=>`scaleZ(${pos()})`])();
const many=(f,a,b,s)=>{const n=a+R(b-a+1);return Array.from({length:n},f).join(s)};
const shadow=(box)=>()=>`${box&&R(5)==0?'inset ':''}${px()} ${px()} ${fplen()}${box?' '+px():''} ${col()}`;
const filt=()=>P([()=>`blur(${ppx()})`,()=>`brightness(${pos()})`,()=>`contrast(${pos()})`,()=>`grayscale(${pos()})`,()=>`hue-rotate(${ang()})`,()=>`invert(${pos()})`,()=>`opacity(${pos()})`,()=>`saturate(${pos()})`,()=>`sepia(${pos()})`,()=>`drop-shadow(${px()} ${px()} ${ppx()} ${col()})`])();
const posi=()=>P(['left','center','50%','right top',`${len()} ${len()}`,`${px()}`,'0 0','right 10px bottom 5px']);
const G={
opacity:()=>P(['0','1','.5','.33','2','-1','40%']),color:col,backgroundColor:col,borderTopColor:col,outlineColor:col,fill:()=>P(['none',col()]),stroke:()=>P(['none',col()]),
width:()=>P(['auto',plen(),plen()]),height:()=>P(['auto',plen(),plen()]),minWidth:()=>P(['auto',plen(),plen()]),maxWidth:()=>P(['none',plen(),plen()]),maxHeight:()=>P(['none',plen(),plen()]),
left:()=>P(['auto',len(),len()]),top:()=>P(['auto',len(),len()]),marginLeft:()=>P([px(),px(),len()]),marginTop:px,paddingLeft:plen,paddingTop:ppx,textIndent:len,
transform:()=>P(['none',many(tf1,1,3,' '),many(tf1,1,2,' '),many(tf1,1,1,' ')]),translate:()=>P(['none',len(),`${len()} ${len()}`,`${len()} ${len()} ${px()}`]),rotate:()=>P(['none',ang(),ang(),`x ${ang()}`,`1 1 0 ${ang()}`]),scale:()=>P(['none',num(),`${num()} ${num()}`,`${num()} ${num()} ${num()}`,'50%']),
transformOrigin:()=>P(['left','center','50%','right top',`${len()} ${len()}`,px()]),filter:()=>P(['none',filt(),many(filt,1,3,' ')]),backdropFilter:()=>P(['none',filt()]),boxShadow:()=>P(['none',shadow(1)(),many(shadow(1),1,3,',')]),textShadow:()=>P(['none',many(shadow(0),1,2,',')]),
clipPath:()=>P(['none',()=>`inset(${many(len,1,4,' ')})`,()=>`inset(${len()} round ${plen()})`,()=>`circle(${plen()})`,()=>`circle(${plen()} at ${len()} ${len()})`,()=>`ellipse(${plen()} ${plen()})`,()=>`polygon(${many(()=>len()+' '+len(),3,3,',')})`,()=>`polygon(${many(()=>len()+' '+len(),3,4,',')})`].map(f=>typeof f=='string'?f:f())),
backgroundPosition:()=>many(posi,1,2,','),backgroundSize:()=>many(()=>P(['auto','cover',plen(),`${plen()} ${plen()}`,`${plen()} auto`]),1,2,','),objectPosition:posi,
zIndex:()=>P(['auto','1','5','-3','10']),order:()=>P(['0','1','5','-3']),flexGrow:pos,flexShrink:pos,flexBasis:()=>P(['auto',plen(),plen()]),fontWeight:()=>P(['400','700','bold','normal','100','950']),fontSize:()=>P([ppx(),pos()+'em',R(200)+'%','large']),lineHeight:()=>P(['normal',pos(),ppx(),R(200)+'%',pos()]),letterSpacing:()=>P(['normal',flen()]),
visibility:()=>P(['visible','hidden','collapse']),borderTopWidth:()=>fplen(),outlineWidth:()=>fplen(),outlineOffset:flen,borderTopLeftRadius:()=>P([plen(),`${plen()} ${plen()}`]),borderRadius:plen,borderSpacing:()=>P([ppx(),`${ppx()} ${ppx()}`]),
aspectRatio:()=>P(['auto','1','4 / 3','2','auto 1 / 2']),rowGap:plen,columnGap:plen,
strokeDasharray:()=>P(['none',many(pos,1,3,',')]),strokeDashoffset:len,strokeWidth:pos,strokeOpacity:()=>P(['0','1','.5']),fillOpacity:()=>P(['0','1','.5']),
perspective:()=>P(['none',ppx()]),verticalAlign:()=>P(['top','baseline',len()]),
fontStretch:()=>P(['normal','50%','condensed','150%']),fontStyle:()=>P(['normal','italic','oblique 10deg','oblique 30deg']),
gridTemplateColumns:()=>P(['none',`${plen()} 1fr`,`${plen()} 2fr`,`${plen()}`,`minmax(${ppx()},1fr)`]),display:()=>P(['none','block','flex']),textAlign:()=>P(['left','right']),float:()=>P(['left','none']),overflowX:()=>P(['hidden','visible']),backgroundImage:()=>P(['none','linear-gradient(red, blue)']),
'--l':flen,'--c':col,'--a':ang,'--i':()=>P(['0','3','10','-4']),'--lp':len,'--nn':()=>many(num,1,3,' '),'--w':()=>P(['a','b']),'--p':()=>R(100)+'%','--u':()=>P(['a','10px','b c'])
};
const ease=()=>P(['linear','linear','ease','ease-in','ease-out','ease-in-out','steps(3)','steps(4,start)','steps(3,jump-none)','steps(2,jump-both)','cubic-bezier(.2,-1,.3,2)','cubic-bezier(.5,0,0,1)','linear(0, .5 20%, 1)','step-start','step-end']);
const comp=()=>P(['replace','replace','replace','add','accumulate']);
const kebab=p=>p.startsWith('--')?p:p.replace(/[A-Z]/g,c=>'-'+c.toLowerCase());
const read=(cs,p)=>p.startsWith('--')?cs.getPropertyValue(p):cs[p];
const set=(el,p,v)=>p.startsWith('--')?el.style.setProperty(p,v):el.style[p]=v;
