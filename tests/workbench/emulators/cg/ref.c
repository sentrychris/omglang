#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/core/timing.h>
#include <mgba/internal/gba/gba.h>
#include <mgba/internal/gba/savedata.h>
#include <mgba-util/vfs.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
static int lum=0x80, tx,ty,gz; static int rum=0;
static uint8_t rl(struct GBALuminanceSource*s){return lum;} static void sl(struct GBALuminanceSource*s){}
static int32_t rx(struct mRotationSource*s){return tx;} static int32_t ry(struct mRotationSource*s){return ty;} static int32_t rz(struct mRotationSource*s){return gz;} static void sr(struct mRotationSource*s){}
static void sru(struct mRumble*r,int e){rum=e;}
static struct GBALuminanceSource LS={sl,rl}; static struct mRotationSource RS={sr,rx,ry,rz}; static struct mRumble RU={sru};
static int fl(int a,int b){int q=a/b; return a%b<0?q-1:q;}
int main(int c,char**v){ char p[300]; mLogSetDefaultLogger(&L); sprintf(p,"%s.gba",v[1]);
 struct mCore*k=mCoreFind(p); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,p);
 sprintf(p,"%s.refsav",v[1]); remove(p); struct VFile*sv=VFileOpen(p,O_CREAT|O_RDWR); k->loadSave(k,sv);
 k->rtc.override=RTC_FIXED; k->rtc.value=atoll(v[2]);
 k->setPeripheral(k,mPERIPH_ROTATION,&RS); k->setPeripheral(k,mPERIPH_RUMBLE,&RU); k->setPeripheral(k,mPERIPH_GBA_LUMINANCE,&LS);
 k->reset(k); struct GBA*g=k->board; sprintf(p,"%s.ops",v[1]); FILE*f=fopen(p,"r"); char l[99],o; unsigned a,b;
 while(fgets(l,99,f)){ b=0; if(sscanf(l,"%c %x %x",&o,&a,&b)<2)continue;
  if(o=='b')k->busWrite8(k,a,b); if(o=='h')k->busWrite16(k,a,b); if(o=='w')k->busWrite32(k,a,b);
  if(o=='B')printf("%x\n",k->busRead8(k,a)); if(o=='H')printf("%x\n",k->busRead16(k,a)&0xffff); if(o=='G')printf("%x\n",k->busRead16(k,a)&4); if(o=='L')printf("%x\n",k->busRead16(k,a)&8); if(o=='S')printf("%x\n",k->busRead16(k,a)&2); if(o=='W')printf("%x\n",k->busRead32(k,a));
  if(o=='x'){tx=-fl((int)a*0xE0,100)*(1<<21);ty=-fl((int)b*0xE0,100)*(1<<21);} if(o=='z')gz=fl((int)a*0x320,100)*(1<<21); if(o=='l')lum=0xE8-(int)a*0x98/100; if(o=='R')printf("%x\n",rum);
  if(o=='t'){int32_t t=mTimingCurrentTime(&g->timing)+a; while((int32_t)(t-mTimingCurrentTime(&g->timing))>0)k->step(k);} }
 fprintf(stderr,"%s: savedata type %d hw %x\n",v[1],g->memory.savedata.type,g->memory.hw.devices);
 k->deinit(k); return 0;}
