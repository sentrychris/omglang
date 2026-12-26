#include <mgba/flags.h>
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
static unsigned seed; static unsigned rnd(unsigned n){ seed=(seed*1103515245u+12345)&0x7FFFFFFF; return (seed>>8)%n; }
static struct mCore*k; static unsigned keys; static struct mTimingEvent ev; static int n;
static void press(struct mTiming*t,void*c,uint32_t late){ mTimingSchedule(t,&ev,280896-late); if(n++%8==0){ unsigned b=rnd(20); if(b<10)keys|=1u<<b; else keys=0; k->setKeys(k,keys); } }
int main(int c,char**v){ mLogSetDefaultLogger(&L); int fr=atoi(v[2]); seed=atoi(v[3]); unsigned at=strtoul(v[4],0,16);
 k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); mCoreLoadForeignConfig(k,&k->config); k->reset(k);
 struct GBA*g=k->board; ev.callback=press; ev.name="press"; k->runFrame(k); int w=(int)(g->video.event.when-mTimingCurrentTime(&g->timing)); mTimingSchedule(&g->timing,&ev,w-1008+100000);
 while((int)g->video.frameCounter<fr){ k->step(k); if((unsigned)g->cpu->gprs[15]==at){ printf("%d line %d:",g->video.frameCounter,g->video.vcount); for(int i=5;i<c;i++) printf(" %08X",k->busRead32(k,strtoul(v[i],0,16))); puts(""); } }
 return 0; }
