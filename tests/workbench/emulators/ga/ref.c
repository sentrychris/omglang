/* ref ROM FRAMES EVERY SEED OUT : random buttons every 8 pictures, 100000 clocks after the picture's end */
#include <mgba/flags.h>
#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/core/timing.h>
#include <mgba/internal/gba/gba.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
static unsigned seed; static unsigned rnd(unsigned n){ seed=(seed*1103515245u+12345)&0x7FFFFFFF; return (seed>>8)%n; }
static struct mCore*k; static unsigned keys; static struct mTimingEvent ev; static int n;
static void press(struct mTiming*t,void*c,uint32_t late){ mTimingSchedule(t,&ev,280896-late); if(n++%8==0){ unsigned b=rnd(20); if(b<10)keys|=1u<<b; else keys=0; k->setKeys(k,keys); } }
int main(int c,char**v){ mLogSetDefaultLogger(&L); int fr=atoi(v[2]),every=atoi(v[3]); seed=atoi(v[4]);
 k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1); mCoreConfigSetDefaultValue(&k->config,"idleOptimization","ignore");
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); mCoreLoadForeignConfig(k,&k->config); k->reset(k);
 struct GBA*g=k->board; g->allowOpposingDirections=true; ev.callback=press; ev.name="press"; ev.priority=0; FILE*o=fopen(v[5],"wb");
 for(int f=1;f<=fr;f++){ k->runFrame(k);
  if(f==1){ int at=(int)(g->video.event.when-mTimingCurrentTime(&g->timing)); if(getenv("DBG"))printf("line %d next in %d clock %d\n",g->video.vcount,at,mTimingCurrentTime(&g->timing)); mTimingSchedule(&g->timing,&ev,at-1008+100000); }
  if(f%every==0) for(int i=0;i<38400;i++){ unsigned x=px[i],y=(x>>3&31)|(x>>11&31)<<5|(x>>19&31)<<10; fputc(y,o); fputc(y>>8,o); } }
 fclose(o); return 0; }
