#include <mgba/flags.h>
/* gen SEED COUNT KINDS OUT: random codes for the GBA, what they mean decided by libmgba.
   kinds: g GameShark 1/2, a Action Replay 3, c CodeBreaker with keys, p CodeBreaker plain; x: as g and a, not encrypted
   OUT, one case after another: line "K n", n lines of codes, then before and after in hex (EWRAM 256, IWRAM 256, ROM 256) */
#include <mgba/core/core.h>
#include <mgba/core/cheats.h>
#include <mgba/internal/gba/cheats.h>
#include <mgba/core/log.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){} static struct mLogger LG={.log=nolog};
static unsigned long long S; static unsigned R(unsigned n){ S=S*6364136223846793005ull+1442695040888963407ull; unsigned v=(S>>33)^(S>>50); return v%n; }
typedef unsigned u32; typedef unsigned char u8;
static u32 GS[4]={0x09F4FBBD,0x9681884A,0x352027E9,0xF3DEE5A7},AR[4]={0x7AA9648F,0x7FAE6994,0xC0EFAAD5,0x42712C57};
static void tea(u32*A,u32*V,u32*s){ u32 a=*A,v=*V; for(u32 i=1;i<=32;i++){ a+=(v*16+s[0])^(v+i*0x9E3779B9u)^(v/32+s[1]); v+=(a*16+s[2])^(a+i*0x9E3779B9u)^(a/32+s[3]); } *A=a;*V=v; }
/* CodeBreaker: the inverse of the description's decryption */
static u32 rs; static u32 rnd(void){ u32 a=rs*0x41C64E6Du+0x3039,b=a*0x41C64E6Du+0x3039,c=b*0x41C64E6Du+0x3039; rs=c; return (a<<14&0xC0000000u)|(b>>1&0x3FFF8000u)|(c>>16&0x7FFF); }
static u8 sw[48]; static u32 k0,k1,k2,k3,mst;
static void seed(u32 a,u32 b){ for(int i=0;i<48;i++)sw[i]=i; rs=0x1111^(b&255); for(int i=0;i<80;i++){ int x=rnd()%48,y=rnd()%48; u8 t=sw[x];sw[x]=sw[y];sw[y]=t; } mst=a; rs=0x4EFAD1C3; for(u32 i=0;i<(a>>24)-0x90;i++)rs=rnd(); k2=rnd();k3=rnd()&0xFFFF; rs=0xF254^(b>>8); for(u32 i=0;i<b>>8;i++)rs=rnd(); k0=rnd();k1=rnd()&0xFFFF; }
static void ld(u8*c,u32 a,u32 b){c[0]=a>>24;c[1]=a>>16;c[2]=a>>8;c[3]=a;c[4]=b>>8;c[5]=b;} static void sto(u8*c,u32*a,u32*b){*a=(u32)c[0]<<24|c[1]<<16|c[2]<<8|c[3];*b=c[4]<<8|c[5];}
static void enc(u32*A,u32*B){ u8 c[6]; ld(c,*A^k2,*B^k3); c[0]^=mst; for(int i=1;i<=5;i++)c[i]^=(u8)mst^c[i-1] ; 
  /* undo: buffer[i]^=master^buffer[i-1] was done from 5 to 1 with old values, so forward with new values */
  c[5]^=mst>>8; for(int i=4;i>=0;i--)c[i]^=(u8)(mst>>8)^c[i+1]; u32 a,b; sto(c,&a,&b); a^=k0;b^=k1; ld(c,a,b);
  for(int i=0;i<48;i++){ int j=sw[i],x=c[i>>3]>>(i&7)&1,y=c[j>>3]>>(j&7)&1; if(x!=y){c[i>>3]^=1<<(i&7);c[j>>3]^=1<<(j&7);} } sto(c,A,B); }
static u32 adr(int w){ u32 a=(R(2)?0x02000000:0x03000000)+R(200); return a&~(w-1); }
static u32 val(int w){ if(R(3))return R(4)*(w==1?1:R(2)?1:0x0101); u32 v=(u32)R(65536)<<16|R(65536); return w==1?v&255:w==2?v&65535:v; }
static u32 par(int w){ u32 a=adr(w); return (a>>4&0xF00000)|(a&0xFFFFF); }
int main(int c,char**v){ mLogSetDefaultLogger(&LG); int seedn=atoi(v[1]),cnt=atoi(v[2]); FILE*o=fopen(v[4],"w"); static u8 rom[0x8000]; for(int i=0;i<sizeof rom;i++)rom[i]=0; rom[0]=0xFE;rom[1]=0xFF;rom[2]=0xFF;rom[3]=0xEA; memcpy(rom+0xA0,"CHEATTEST",9); rom[0xB2]=0x96; for(int i=0;i<256;i++)rom[0x200+i]=i;
 FILE*g=fopen("ch.gba","wb"); fwrite(rom,1,sizeof rom,g); fclose(g);
 for(int n=0;n<cnt;n++){ S=(seedn+n)*7919ull+99; for(int i=0;i<6;i++)R(2); char k=v[3][R(strlen(v[3]))];
  struct mCore*q=mCoreFind("ch.gba"); q->init(q); mCoreInitConfig(q,NULL); mCoreConfigSetDefaultIntValue(&q->config,"skipBios",1); static uint32_t px[240*160]; q->setVideoBuffer(q,px,240); mCoreLoadFile(q,"ch.gba"); q->reset(q);
  u32 L[64][2]; int m=0,d16=(k=='g'||k=='a'||k=='x'); int xk=R(2); char kk=k=='x'?(xk?'g':'a'):k; int nc=1+R(7),blk=0,ask=0,since=0;
  if(k=='c'){ L[m][0]=0x90000000u|R(16)<<24|R(256)<<16|R(65536); L[m++][1]=R(65536); }
  for(int i=0;i<nc;i++){ u32 a=0,b=0;
   if(kk=='g'){ int t=R(8); if(ask&&t==3)t=1; ask=t>=4&&t<=6; if(t<3){int w=1<<t; a=t<<28|adr(w);b=val(w);} else if(t==3){a=0x60000000u|(0x200+R(100)*2)/2;b=R(65536);} else if(t<6){a=0xD0000000u|adr(2);b=val(2);} else if(t==6){a=0xE0000000u|(R(3)+1)<<16|val(2);b=adr(2);} else {a=0x02000000u|adr(1);b=val(4);a=a&~3u|0x20000000u;} }
   else if(kk=='a'){ int t=R(10); if(ask&&(t==8||t==7||t==2||t==9))t=1; if(t==7&&since<1)t=1; ask=t>=4&&t<7; since++; int z=R(3),w=1<<z; if(t<2){a=par(w)|z<<25;b=val(w);if(z<2&&R(2))b|=R(4)<<(8*w);} else if(t==2){ a=par(4)&~3u|(0x40+2*z)<<24; b=val(w); u32 p=(a&0xF00000)<<4|(a&0xFFFFF); /* pointer goes in below */ if(m<62){ L[m][0]=0x04000000|(a&0xFFFFFF); L[m++][1]=(R(2)?0x02000000:0x03000000)+(R(100)&~3); } if(z<2)b|=R(5)<<(8*w); }
     else if(t==3){ a=par(w)|(0x80+2*z)<<24; b=val(w); } else if(t<7){ int cn=1+R(7),ac=R(blk?2:3); if(ac==1)ac=0; if(ac==2)blk=1,since=0; a=par(w)|(cn<<3|z<<1|ac<<6)<<24; b=val(w); if(cn==3||cn==4)b&=w==1?0x7F:w==2?0x7FFF:0x7FFFFFFF; }
     else if(t==7){ a=0; if(!blk)continue; b=R(2)&&blk==1?(blk=2,0x60000000):(blk=0,0x40000000); } else if(t==8){ b=0x18000000|R(4)<<25|(0x200+R(100)*2)/2; L[m][0]=0;L[m++][1]=b; a=R(65536);b=0; }
     else { b=par(w)|(0x80+2*z)<<24; L[m][0]=0;L[m++][1]=b; a=val(w); b=R(4)<<24|(1+R(6))<<16|R(5); } }
   else { int t=R(12); int T[12]={2,3,4,6,7,8,10,11,12,14,15,13}; t=T[t]; if(t==13){a=0xD0000020;b=1<<R(10);} else if(t==4){ L[m][0]=0x40000000u|adr(2);L[m++][1]=val(2); a=R(4)<<16|(1+R(6));b=R(5)*2; } else { a=(u32)t<<28|adr(t==3?1:2); b=t==3?val(1):val(2); if(t==11||t==12)b&=0x7FFF;} }
   L[m][0]=a;L[m++][1]=b; if(m>60)break; } if(blk&&kk=='a'){L[m][0]=0;L[m++][1]=0x40000000;} if(m==0)continue;
  fprintf(o,"%c %d\n",k=='x'?(xk?'G':'A'):k,m); struct mCheatDevice*dv=q->cheatDevice(q); struct mCheatSet*st=dv->createSet(dv,"x"); int ok=1;

  if(k=='x'){ struct GBACheatSet*gs=(struct GBACheatSet*)st; gs->gsaVersion=xk?2:4; }
  for(int i=0;i<m;i++){ u32 a=L[i][0],b=L[i][1]; char s[40]; if(k=='g')tea(&a,&b,GS); if(k=='a')tea(&a,&b,AR); if(k=='c'){ if(i==0)seed(a,b); else enc(&a,&b); }
    if(d16)sprintf(s,"%08X %08X",a,b); else sprintf(s,"%08X %04X",a,b); fprintf(o,"%s\n",s); bool r=mCheatAddLine(st,s,kk=='g'?GBA_CHEAT_GAMESHARK:kk=='a'?GBA_CHEAT_PRO_ACTION_REPLAY:GBA_CHEAT_CODEBREAKER); if(!r)ok=0; }
  mCheatAddSet(dv,st); for(int t=0;t<2;t++){ if(t==0)for(int i=0;i<512;i++){ q->busWrite8(q,(i<256?0x02000000:0x02FFFF00)+i+(i<256?0:0),0); u8 b=R(3)?R(4):R(128); q->busWrite8(q,i<256?0x02000000+i:0x03000000+i-256,b); }
    for(int i=0;i<256;i++)fprintf(o,"%02x",q->busRead8(q,0x02000000+i)); for(int i=0;i<256;i++)fprintf(o,"%02x",q->busRead8(q,0x03000000+i)); for(int i=0;i<256;i++)fprintf(o,"%02x",q->busRead8(q,0x08000200+i)); fprintf(o,"\n"); if(t==0)mCheatRefresh(dv,st); }
  fprintf(o,"%s\n",ok?"ok":"refused"); q->deinit(q); } fclose(o); }
