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
int main(int c,char**v){ mLogSetDefaultLogger(&L); struct mCore*k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); k->reset(k); struct GBA*g=k->board; struct ARMCore*a=k->cpu; long lim=atol(v[2])*280896; int n=0,q=0;
 while(1){ uint32_t t=mTimingCurrentTime(&g->timing); if(t>lim)break; unsigned op=a->prefetch[0]; int T=a->executionMode==MODE_THUMB; int s=-1; if(T&&(op>>8)==0xDF)s=op&255; if(!T&&(op>>24)==0xEF)s=(op>>16)&255;
  if(s>=0&&a->gprs[15]>0x4000&&n<atoi(v[3])){ printf("SWI %d at %.2f lr %x\n",s,t/280896.0,a->gprs[14]); n++;}
  k->step(k);} }
