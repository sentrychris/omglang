#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/core/timing.h>
#include <mgba/internal/gba/gba.h>
#include <mgba/internal/arm/arm.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
int main(int c,char**v){ mLogSetDefaultLogger(&L);
 for(int i=1;i<c;i++){ struct mCore*k=mCoreFind(v[i]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[i]); k->reset(k);
 struct GBA*g=k->board; struct ARMCore*a=k->cpu; uint32_t s=0; long n=0;
 while(a->gprs[15]!=0x080000D4+4 && n++<100000) k->step(k); s=mTimingCurrentTime(&g->timing);
 while(a->gprs[15]!=0x080000D8+4 && n++<100000000) k->step(k);
 unsigned h=0; int dst=0x02020000; for(int j=0;j<65536;j++) h=h*31+k->busRead8(k,dst+j); for(int j=0;j<4096;j++) h=h*31+k->busRead8(k,0x06000000+j);
 printf("%s %d %x\n",v[i],(int)(mTimingCurrentTime(&g->timing)-s),h); k->deinit(k);} }
