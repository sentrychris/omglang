#include <unistd.h>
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
int main(int c,char**v){ mLogSetDefaultLogger(&L); int seed=atoi(v[1]),cnt=atoi(v[2]); char kind[64]; strcpy(kind,v[3]); char*grp=strchr(kind,':'); *grp++=0; FILE*f=fopen(v[4],"wb");
 static unsigned char rom[0x1000]; rom[3]=0xEA; rom[2]=0; rom[0]=0x2E; rom[0xB2]=0x96; rom[0xC0]=0xFE; rom[0xC1]=rom[0xC2]=0xFF; rom[0xC3]=0xEA;
 if(access("/tmp/w/al/loop.gba",0)){FILE*g=fopen("/tmp/w/al/loop.gba","wb"); fwrite(rom,1,sizeof rom,g); fclose(g);}
 struct mCore*k=mCoreFind("/tmp/w/al/loop.gba"); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1); static uint32_t px[240*160]; k->setVideoBuffer(k,px,240);
 mCoreLoadFile(k,"/tmp/w/al/loop.gba");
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
  static unsigned char tab[4+2560]; memset(tab,0,sizeof tab); char G=grp[R(strlen(grp))]; int dst=0,cn=1; int smooth=R(3);
  if(G=='s'){ int bgn=R(4); cn=2*(1+R(4-bgn)); dst=0x10+4*bgn; }
  if(G=='a'){ dst=0x20+16*R(2); cn=8; } if(G=='q'){ dst=0x20+16*R(2); cn=4; } if(G=='r'){ dst=0x28+16*R(2); cn=4; }
  if(G=='w'){ dst=0x40; cn=2; } if(G=='i'){ dst=0x48; cn=2; } if(G=='v'){ dst=0x44; cn=2; } if(G=='b'){ dst=0x50; cn=3; } if(G=='d'){ dst=0; cn=1; } if(G=='e'){ dst=0; } if(G=='c'){ dst=8; cn=4; } if(G=='m'){ dst=0x4C; cn=1; } if(G=='p'){ dst=0x1000|2*R(500); cn=1+R(8); }
  if(G=='e'){ io[1]|=15; k->busWrite16(k,0x04000000,io[0]|io[1]<<8); } w16(tab,0,dst); w16(tab,2,cn);
  for(int i=0;i<cn;i++){ int at=dst+2*i; unsigned x=dst&0x1000?R(0x8000):io[at]|io[at+1]<<8; for(int y=0;y<160;y++){ int ch=smooth==0||(smooth==1&&one(20))||(smooth==2&&one(3)); unsigned r=R(65536);
     if(dst&0x1000){ if(ch)x=r&0x7FFF; }
     else if(at>=0x20&&at<0x40){ int o=at&15; if(o<8){ if(ch)x=(x+(int)R(65)-32)&0xFFFF; } else if(o==8||o==12){ if(ch)x=r; } else if(ch)x=R(4)?R(3):0x0FFF; }
     else if(at==0){ if(ch){ int b=8+R(8); x^=1u<<b; if(b>12&&!strchr(kind,'w'))x&=0x1FFF; if(R(6)==0&&strchr(kind,88))x^=0x80; } }
     else if(at>=8&&at<16){ if(ch){ int blk=(int[]){1,2,2,4}[x>>14]; x=(x&0xC0C0)|(r&0x200F)|R(33-blk)<<8; } }
     else if(at==0x4C){ if(ch)x=r&0x3333; } else if(at>=0x40&&at<0x48){ if(ch){ int p=R(at<0x44?241:161),q=R(at<0x44?241:161); if(p>q&&R(5)){int t=p;p=q;q=t;} x=p<<8|q; } }
     else if(at==0x48||at==0x4A){ if(ch)x=r&0x3F3F; } else if(at==0x50){ if(ch)x=r&0x3FFF; } else if(at==0x52){ if(ch)x=R(17)|R(17)<<8; } else if(at==0x54){ if(ch)x=R(17); }
     else if(ch) x=smooth==1?(x+R(9)-4)&0x1FF:r&0x1FF;
     if(G=='e'){ x=io[0]|io[1]<<8|0xF00; int L=y+1; for(int b=0;b<4;b++){ int nn=1+b+4*(L/20&1), ph=L%20; if(L>=20&&ph>=4&&ph<4+nn)x&=~(1u<<(8+b)); } }
     w16(tab,4+2*(y*cn+i),x); } }
  for(int i=0;i<2;i++) k->runFrame(k);
  for(int i=0;i<2560;i+=2) k->busWrite16(k,0x02000000+i,tab[4+i]|tab[5+i]<<8);
  k->busWrite32(k,0x040000B0,0x02000000); k->busWrite32(k,0x040000B4,dst&0x1000?0x05000000|(dst&0x3FF):0x04000000|dst); k->busWrite16(k,0x040000B8,cn); k->busWrite16(k,0x040000BA,0xA260);
  k->runFrame(k);
  static unsigned char out[76800]; for(int i=0;i<38400;i++){ unsigned p=px[i]; w16(out,2*i,(p>>3&31)|(p>>11&31)<<5|(p>>19&31)<<10);} fwrite(tab,1,sizeof tab,f); fwrite(io,1,0x60,f); fwrite(pal,1,1024,f); fwrite(oam,1,1024,f); fwrite(vram,1,98304,f); fwrite(out,1,76800,f); }
 fclose(f); }
