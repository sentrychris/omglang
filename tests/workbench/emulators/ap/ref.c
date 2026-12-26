#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/internal/gba/gba.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
/* ref SEED COUNT KIND OUT: random pictures as mGBA draws them. For each: 0x60 bytes of registers,
   1024 of palette, 1024 of OAM, 98304 of VRAM, 240x160 dots of 15 bits */
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
static unsigned long long S; static unsigned R(unsigned n){ S=S*6364136223846793005ull+1442695040888963407ull; return (unsigned)(S>>33)%n; }
static unsigned char io[0x60],pal[1024],oam[1024],vram[98304];
static void w16(unsigned char*p,int at,unsigned v){p[at]=v;p[at+1]=v>>8;}
static int one(int pct){return (int)R(100)<pct;}
int main(int c,char**v){ mLogSetDefaultLogger(&L); int seed=atoi(v[1]),cnt=atoi(v[2]); const char*kind=v[3]; FILE*f=fopen(v[4],"wb");
 static unsigned char rom[0x1000]; rom[3]=0xEA; rom[2]=0; rom[0]=0x2E; rom[0xB2]=0x96; rom[0xC0]=0xFE; rom[0xC1]=rom[0xC2]=0xFF; rom[0xC3]=0xEA;
 FILE*g=fopen("/tmp/w/ap/loop.gba","wb"); fwrite(rom,1,sizeof rom,g); fclose(g);
 struct mCore*k=mCoreFind("/tmp/w/ap/loop.gba"); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1); static uint32_t px[240*160]; k->setVideoBuffer(k,px,240);
 mCoreLoadFile(k,"/tmp/w/ap/loop.gba");
 for(int n=seed;n<seed+cnt;n++){ S=n*7919ull+12345; for(int i=0;i<5;i++)R(2);
  int all=!strcmp(kind,"all"); int win=all||strchr(kind,'w'),mos=all||strchr(kind,'m'),bld=all||strchr(kind,'b'),obj=all||strchr(kind,'o'),aff=all||strchr(kind,'a'),wild=strchr(kind,'x')!=0;
  memset(io,0,sizeof io); memset(oam,0,sizeof oam);
  int mode= aff? (int[]){0,0,1,1,2,2,3,4,5}[R(9)]:0; if(strchr(kind,'t'))mode=0; if(strchr(kind,'p'))mode=3+R(3);
  unsigned d=mode|R(2)<<4|R(2)<<5|R(2)<<6|R(16)<<8|(R(4)?0xF00&~(1u<<(8+R(4))):0)|(obj?one(85)<<12:0)|(win?R(8)<<13:0); w16(io,0,d);
  for(int b=0;b<4;b++){ unsigned x=R(4)|R(4)<<2|(mos?one(35)<<6:0)|R(2)<<7|R(32)<<8|R(2)<<13|R(4)<<14; if(!strchr(kind,87)){ int sz=x>>14&3, n=(mode==2||mode==1&&b==2)?(int[]){1,1,2,8}[sz]:(int[]){1,2,2,4}[sz], sb=x>>8&31; if(sb>32-n)sb=32-n; x=x&~0x1F00u|sb<<8; } w16(io,8+2*b,x); w16(io,0x10+4*b,R(512)); w16(io,0x12+4*b,R(512)); }
  for(int b=0;b<2;b++){ int o=0x20+16*b; int big=one(20)?0x7FFF:0x280; for(int i=0;i<4;i++) w16(io,o+2*i,(i==0||i==3)&&one(60)?0x100+(int)R(3)*0x40-0x40:(int)R(2*big)-big); 
    for(int i=0;i<2;i++){ unsigned r=wild&&one(30)?R(0x10000000):(unsigned)((int)R(0x40000)-0x18000)&0x0FFFFFFF; w16(io,o+8+4*i,r&0xFFFF); w16(io,o+10+4*i,r>>16);} }
  if(win){ for(int i=0;i<2;i++){ int a=R(241),b=R(241); if(a>b&&!wild&&!one(15)){int t=a;a=b;b=t;} if(wild&&one(20))b=R(256),a=R(256); w16(io,0x40+2*i,a<<8|b); a=R(161);b=R(161); if(a>b&&!wild&&!one(15)){int t=a;a=b;b=t;} if(wild&&one(20))b=R(256),a=R(256); w16(io,0x44+2*i,a<<8|b);} w16(io,0x48,R(65536)&0x3F3F); w16(io,0x4A,R(65536)&0x3F3F);} 
  if(mos) w16(io,0x4C,one(30)?R(65536):R(65536)&0x3333);
  if(bld){ w16(io,0x50,R(0x4000)); w16(io,0x52,wild?R(65536)&0x1F1F:R(17)|R(17)<<8); w16(io,0x54,wild?R(32):R(17)); }
  for(int i=0;i<512;i++) w16(pal,2*i,R(0x8000));
  int style=R(3); /* noise, sparse, blocks of few colours */
  for(int i=0;i<98304;i+=2){ unsigned x=R(65536); if(style==1){ if(R(2))x&=0xFF; if(R(2))x&=0xF0F0; if(R(3)==0)x=0;} else if(style==2){ x=(x&0x3)*0x1111; if(R(3)==0)x=0; } w16(vram,i,x); }
  for(int i=0;i<32;i++) for(int j=0;j<4;j++){ int big=one(20)?0x7FFF:0x280; w16(oam,32*i+8*j+6,(j==0||j==3)&&one(60)?0x100+(int)R(3)*0x80-0x80:(int)R(2*big)-big); }
  if(strchr(kind,'z'))memset(vram+0x10000,0,0x8000);
  int full=R(128);
  for(int i=0;i<128;i++){ unsigned a0=strchr(kind,'h')?R(40)+60:R(256),a1=R(512)|R(4)<<14,a2=R(65536); a0|=R(3)<<14; if(aff&&one(35)){a0|=0x100|R(2)<<9;a1|=R(32)<<9;} else { if(i>full)a0|=0x200; a1|=R(4)<<12; }
   if(bld||win) a0|=(one(60)?0:(bld?R(3):R(2)*2))<<10; if(mos&&one(30))a0|=1<<12; if(one(40))a0|=1<<13; if(i>full&&(a0&0x100))a0&=~0xFFu,a0|=165; w16(oam,8*i,a0); w16(oam,8*i+2,a1); w16(oam,8*i+4,a2); }
  k->reset(k); for(int i=0;i<98304;i+=2) k->busWrite16(k,0x06000000+i,vram[i]|vram[i+1]<<8); for(int i=0;i<1024;i+=2){ k->busWrite16(k,0x05000000+i,pal[i]|pal[i+1]<<8); k->busWrite16(k,0x07000000+i,oam[i]|oam[i+1]<<8);} 
  for(int i=0;i<0x56;i+=2) if(i!=4&&i!=6&&i!=2) k->busWrite16(k,0x04000000+i,io[i]|io[i+1]<<8);
  for(int i=0;i<3;i++) k->runFrame(k);
  static unsigned char out[76800]; for(int i=0;i<38400;i++){ unsigned p=px[i]; w16(out,2*i,(p>>3&31)|(p>>11&31)<<5|(p>>19&31)<<10);} fwrite(io,1,0x60,f); fwrite(pal,1,1024,f); fwrite(oam,1,1024,f); fwrite(vram,1,98304,f); fwrite(out,1,76800,f); }
 fclose(f); }
