#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/internal/gba/gba.h>
#include <mgba/internal/arm/arm.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
/* peek ROM ADDR: every instruction that changes the word at ADDR, or the CPU's mode */
int main(int c,char**v){ mLogSetDefaultLogger(&L); struct mCore*k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); k->reset(k); struct GBA*g=k->board; struct ARMCore*a=k->cpu; unsigned ad=strtoul(v[2],0,16);
 for(int j=0;j<16384;j+=4){ k->busWrite32(k,0x02000000+j,j*0x01010101u); k->busWrite32(k,0x03000000+j,~j*0x01000193u);}
 unsigned was=k->busRead32(k,ad), mode=a->cpsr.packed&0xff; printf("start %08x mode %02x\n",was,mode); int lines=0;
 for(int n=0;n<3000000&&lines<30;n++){ int t=a->executionMode==MODE_THUMB; unsigned pc=a->gprs[15]-(t?2:4), ins=a->prefetch[0]; if(pc==0x08004000) break; k->step(k); unsigned x=k->busRead32(k,ad), m=a->cpsr.packed&0xff;
  if(x!=was||((m^mode)&0xDF)){ printf("%d pc %08x ins %08x: %08x -> %08x mode %02x -> %02x\n",n,pc,ins,was,x,mode,m); lines++; was=x; } mode=m; } }
