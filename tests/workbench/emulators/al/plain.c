#include <stdio.h>
#include <stdlib.h>
#include <string.h>
/* plain IN OUT: draws the pictures of IN dot by dot, straight from the description of the hardware, and
   writes a file with these instead of mGBA's; says how many are the same as mGBA's within one step */
typedef unsigned char u8; typedef unsigned u32;
static u8 io[0x60],pal[1024],oam[1024],vr[98304]; long tot=0; static int DELAY0=0,N0=0; static u8 tab[2564]; static int AX[2],AY[2],MX[2],MY[2]; static unsigned short ref[38400],out[38400];
static int h16(u8*p,int a){return p[a]|p[a+1]<<8;} static int s16(u8*p,int a){return (short)h16(p,a);}
static int W[3][4]={{8,16,32,64},{16,32,32,64},{8,8,16,32}},H[3][4]={{8,16,32,64},{8,8,16,32},{16,32,32,64}};
static int span(int x,int a,int b){ return a<=b? x>=a&&x<b : x>=a||x<b; }
static int bg(int b,int mode,int X,int Y){ /* palette entry, or 0x8000|colour, or -1 */
  int c=h16(io,8+2*b),mos=h16(io,0x4C),x=X,y=Y; if(c&0x40){ x-=x%((mos&15)+1); y-=y%((mos>>4&15)+1); }
  if(mode==0||(mode==1&&b<2)){ int sx=x+(h16(io,0x10+4*b)&511),sy=y+(h16(io,0x12+4*b)&511),sz=c>>14,m=(c>>8&31)*2048; if(sz&1&&sx&256)m+=2048; if(sz&2&&sy&256)m+=sz==3?4096:2048;
    int a=m+(sy>>3&31)*64+(sx>>3&31)*2; if(a>=65536)return -1; int e=h16(vr,a),r=sy&7,q=sx&7,v; if(e&0x800)r=7-r; if(e&0x400)q=7-q;
    if(c&0x80){ a=(c>>2&3)*16384+(e&1023)*64+r*8+q; v=a<65536?vr[a]:0; return v?v:-1; } a=(c>>2&3)*16384+(e&1023)*32+r*4+q/2; v=a<65536?vr[a]>>(q&1)*4&15:0; return v?(e>>12)*16+v:-1; }
  int o=0x20+16*(b-2); int i2=b-2, rx=c&0x40?MX[i2]:AX[i2], ry=c&0x40?MY[i2]:AY[i2];
  int tx=(rx+s16(io,o)*x)>>8, ty=(ry+s16(io,o+4)*x)>>8;
  if(mode<3){ int dim=128<<(c>>14); if(c&0x2000){tx&=dim-1;ty&=dim-1;} if(tx<0||ty<0||tx>=dim||ty>=dim)return -1; int a=(c>>8&31)*2048+(ty>>3)*(dim/8)+(tx>>3); if(a>=65536)return -1; int v=vr[a]; a=(c>>2&3)*16384+v*64+(ty&7)*8+(tx&7); v=vr[a]; return v?v:-1; }
  int page=(h16(io,0)&0x10)&&mode!=3?0xA000:0; int w=mode==5?160:240,h=mode==5?128:160; if(tx<0||ty<0||tx>=w||ty>=h)return -1;
  if(mode==4){int v=vr[page+ty*w+tx];return v?v:-1;} return 0x8000|(h16(vr,page+2*(ty*w+tx))&0x7FFF); }
/* the sprites at a dot: colour|prio<<16|half<<18, or -1; *win: in the sprite window */
static int obj(int mode,int X,int Y,int*win){ int best=-1,bp=9; *win=0; int d=h16(io,0),mos=h16(io,0x4C);
  for(int i=0;i<128;i++){ int a=h16(oam,8*i),b=h16(oam,8*i+2),c=h16(oam,8*i+4); if((a&0x300)==0x200)continue; int sh=a>>14; if(sh==3)continue; int w=W[sh][b>>14],h=H[sh][b>>14],bw=w,bh=h; if((a&0x300)==0x300)bw*=2,bh*=2;
    int x=b&511; if(x>=256)x-=512; int ty=(Y-(a&255))&255,tx=X-x; if(tx<0||tx>=bw||ty>=bh)continue;
    if(a&0x1000){ tx=X-X%((mos>>8&15)+1)-x; if(tx<0)tx=0; ty-=Y%((mos>>12&15)+1); if(ty<0)ty=0; }
    if(a&0x100){ int g=(b>>9&31)*32; int ux=(s16(oam,g+6)*(tx-bw/2)+s16(oam,g+14)*(ty-bh/2)+w*128)>>8,uy=(s16(oam,g+22)*(tx-bw/2)+s16(oam,g+30)*(ty-bh/2)+h*128)>>8; if(ux<0||uy<0||ux>=w||uy>=h)continue; tx=ux;ty=uy; }
    else { if(b&0x1000)tx=w-1-tx; if(b&0x2000)ty=h-1-ty; }
    int t=c&1023,e=a>>13&1,n,v; if(mode>=3&&t<512)continue; if(d&0x40)n=t+(((ty/8)*(w/8)+tx/8)<<e); else n=((t+(ty/8<<5))&0x3E0)|(((e?t&~1:t)+(tx/8<<e))&31);
    if(e)v=vr[0x10000+((n*32+(ty&7)*8+(tx&7))&0x7FFF)]; else { v=vr[0x10000+((n*32+(ty&7)*4+(tx&7)/2)&0x7FFF)]>>(tx&1)*4&15; if(v)v+=(c>>12)*16; }
    if(!v)continue; if((a>>10&3)==2){*win=1;continue;} int p=c>>10&3; if(p<bp){bp=p;best=(h16(pal,512+2*v)&0x7FFF)|p<<16|((a>>10&3)==1)<<18;} }
  return best; }
static int mix(int a,int b,int ea,int eb){ int r=0; for(int s=0;s<15;s+=5){ int v=((a>>s&31)*ea+(b>>s&31)*eb)>>4; if(v>31)v=31; r|=v<<s;} return r; }
static int sat(int v){return v>16?16:v;}
/* H=1: as the hardware does it: windows open and close, backgrounds show two lines after they are on */
static int HW,wo[2],hist[3];
static void edges(int Y){ for(int i=0;i<2;i++){ if(Y==io[0x45+2*i])wo[i]=1; if(Y==io[0x44+2*i])wo[i]=0; } }
int main(int c,char**v){ if(getenv("H"))HW=1; if(getenv("N"))N0=atoi(getenv("N")); if(getenv("D"))DELAY0=atoi(getenv("D")); FILE*f=fopen(v[1],"rb"),*g=fopen(v[2],"wb"); int n=0,same=0; while(fread(tab,1,2564,f)==2564){ fread(io,1,0x60,f); fread(pal,1,1024,f);fread(oam,1,1024,f);fread(vr,1,98304,f);fread(ref,2,38400,f); int d=h16(io,0),mode=d&7,bad=0,first=-1;
  static u8 io0[0x60],pal0[1024]; memcpy(io0,io,0x60); memcpy(pal0,pal,1024); int dst=h16(tab,0),cn=h16(tab,2);
  for(int i=0;i<2;i++){ int o=0x20+16*i; AX[i]=(h16(io,o+8)|h16(io,o+10)<<16)<<4>>4; AY[i]=(h16(io,o+12)|h16(io,o+14)<<16)<<4>>4; }
  wo[0]=wo[1]=0; for(int k=0;k<2;k++)for(int Y=0;Y<228;Y++)edges(Y); hist[0]=hist[1]=hist[2]=h16(io,0)>>8&15;
  for(int Y=0;Y<160;Y++){ d=h16(io,0); mode=d&7; int real_d=d; edges(Y); hist[2]=hist[1]; hist[1]=hist[0]; hist[0]=d>>8&15; if(HW) d&=~0xF00|((mode<3?hist[2]:hist[1])<<8); int shown=d;
   { int ms=(h16(io,0x4C)>>4&15)+1; if(Y%ms==0||Y==0) for(int i=0;i<2;i++){MX[i]=AX[i];MY[i]=AY[i];} }
   if(!HW){ static int on[4]; static int wasd; for(int b=0;b<4;b++){ if(Y==0)on[b]=(d>>(8+b)&1)?9:0; else if(!(d>>(8+b)&1))on[b]=0; else if(on[b]<9)on[b]++; if(on[b]<=N0&&on[b]<9) d&=~(1<<(8+b)); } wasd=h16(io,0); }
   if(c>4&&n==atoi(v[4])){ int real=h16(io,0),bestn=999,bs=0; for(int S=0;S<16;S++){ int bd=0; for(int X=0;X<240;X++){ int lay=-1,col=h16(pal,0)&0x7FFF; for(int p=0;p<4&&lay<0;p++)for(int b=0;b<4;b++){ int ok=mode==0||(mode==1&&b<3)||(mode==2&&b>1)||(mode>2&&b==2); if(!ok||!(S>>b&1)||(h16(io,8+2*b)&3)!=p)continue; int q=bg(b,mode,X,Y); if(q<0)continue; lay=b; col=q&0x8000?q&0x7FFF:h16(pal,2*q)&0x7FFF; break; } int q=ref[Y*240+X]; if(col!=q)bd++; } if(bd<bestn||(bd==bestn&&S==(real>>8&15))){bestn=bd;bs=S;} } printf("%d:%x>%x%s ",Y,real>>8&15,bs,bestn>9?"?":""); }
   for(int X=0;X<240;X++){ if(d&0x80){ int r=0x7FFF,q=ref[Y*240+X]; out[Y*240+X]=r; if(q!=r){tot++;bad++; if(first<0)first=Y*240+X;} continue; } int ow=0,s=d&0x1000?obj(mode,X,Y,&ow):-1,m=63;
    if(d&0xE000){ int in=h16(io,0x48),o=h16(io,0x4A); if(d&0x2000&&span(X,io[0x41],io[0x40])&&(HW?wo[0]:span(Y,io[0x45],io[0x44])))m=in&63; else if(d&0x4000&&span(X,io[0x43],io[0x42])&&(HW?wo[1]:span(Y,io[0x47],io[0x46])))m=in>>8&63; else if(d&0x8000&&ow)m=o>>8&63; else m=o&63; }
    int col[2]={h16(pal,0)&0x7FFF,h16(pal,0)&0x7FFF},lay[2]={5,5},k=0,half=0;
    for(int p=0;p<4&&k<2;p++){ if(s>=0&&(s>>16&3)==p&&m&16){ lay[k]=4; col[k]=s&0x7FFF; if(k==0)half=s>>18&1; k++; }
      for(int b=0;b<4&&k<2;b++){ int ok=mode==0||(mode==1&&b<3)||(mode==2&&b>1)||(mode>2&&b==2); if(!ok||!(d>>(8+b)&1)||!(m>>b&1)||(h16(io,8+2*b)&3)!=p)continue; int q=bg(b,mode,X,Y); if(q<0)continue; lay[k]=b; col[k++]=q&0x8000?q&0x7FFF:h16(pal,2*q)&0x7FFF; } }
    int bc=h16(io,0x50),al=h16(io,0x52),y=sat(h16(io,0x54)&31),how=bc>>6&3,r=col[0]; int first1=bc>>lay[0]&1,second=bc>>(8+lay[1])&1; if(k==0)second=0;
    if(half&&second) r=mix(col[0],col[1],sat(al&31),sat(al>>8&31)); else if(m&32&&first1){ if(how==1){ if(second)r=mix(col[0],col[1],sat(al&31),sat(al>>8&31)); } else if(how==2) r=mix(col[0],0x7FFF,16-y,y); else if(how==3)r=mix(col[0],0,16-y,0); }
    out[Y*240+X]=r; int q=ref[Y*240+X],b2=0; for(int s=0;s<15;s+=5)if(abs((q>>s&31)-(r>>s&31))>1)b2=1; if(b2){tot++;bad++;if(first<0)first=Y*240+X;} }
   for(int i=0;i<2;i++){ int o=0x20+16*i; if(HW&&(mode==0||!(shown>>(10+i)&1)))continue; AX[i]+=s16(io,o+2); AY[i]+=s16(io,o+6); }
   for(int i=0;i<cn;i++){ u8*p=dst&0x1000?pal+(dst&1023):io+dst; p[2*i]=tab[4+2*(Y*cn+i)]; p[2*i+1]=tab[5+2*(Y*cn+i)]; edges(Y); int at=dst+2*i; if(!(dst&0x1000)&&at>=0x20&&at<0x40&&(at&8)){ int j=at>>4&1,o=0x20+16*j; if((at&15)<12)AX[j]=(h16(io,o+8)|h16(io,o+10)<<16)<<4>>4; else AY[j]=(h16(io,o+12)|h16(io,o+14)<<16)<<4>>4; } } }
  memcpy(io,io0,0x60); memcpy(pal,pal0,1024);
  if(!bad)same++; else if(c>3)printf("%d: %d dots, first x %d y %d ours %x mgba %x\n",n,bad,first%240,first/240,out[first],ref[first]); n++;
  fwrite(tab,1,2564,g);fwrite(io,1,0x60,g);fwrite(pal,1,1024,g);fwrite(oam,1,1024,g);fwrite(vr,1,98304,g);fwrite(out,2,38400,g);} printf("plain and mGBA: %d of %d the same\n",same,n); { extern long tot; printf("dots that differ %ld\n",tot);} }
