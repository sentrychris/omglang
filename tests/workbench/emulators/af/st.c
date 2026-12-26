#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba/internal/gba/gba.h>
#include <mgba/internal/arm/arm.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
/* st ROM: pc, r0-r13 and flags after every instruction outside of the BIOS */
int main(int c,char**v){ mLogSetDefaultLogger(&L); struct mCore*k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); k->reset(k); struct ARMCore*a=k->cpu;
 for(int j=0;j<16384;j+=4){ k->busWrite32(k,0x02000000+j,j*0x01010101u); k->busWrite32(k,0x03000000+j,~j*0x01000193u);}
 for(int n=0;n<200000;n++){ int t=a->executionMode==MODE_THUMB; unsigned pc=a->gprs[15]-(t?2:4), ins=a->prefetch[0]; if(pc==0x08004000) break; int neg=t&&(ins&0xFFC0)==0x4240?(ins&7):-1; k->step(k); if(neg>=0&&(unsigned)a->gprs[neg]==0x80000000u) a->cpsr.v=1;
 if(pc<0x4000) continue; printf("%08x",pc); for(int r=0;r<14;r++) printf(" %08x",a->gprs[r]); printf(" %x\n",(unsigned)a->cpsr.packed>>28); } }
