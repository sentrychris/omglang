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
/* ref TRACE ROMS: registers after every instruction (TRACE=1) or a sum of all of them */
int main(int c,char**v){ mLogSetDefaultLogger(&L); int tr=atoi(v[1]);
 for(int i=2;i<c;i++){ struct mCore*k=mCoreFind(v[i]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[i]); k->reset(k); struct GBA*g=k->board; struct ARMCore*a=k->cpu; unsigned h=0;
 for(int j=0;j<16384;j+=4){ k->busWrite32(k,0x02000000+j,j*0x01010101u); k->busWrite32(k,0x03000000+j,~j*0x01000193u);}
 int s=0; unsigned end=0x08001000+24*0x200; int n=0; for(;n<3000000;n++){ if(a->gprs[15]-4==end && a->executionMode!=MODE_THUMB) break; int neg=a->executionMode==MODE_THUMB && (a->prefetch[0]&0xFFC0)==0x4240 ? (a->prefetch[0]&7) : -1; k->step(k); if(neg>=0 && (unsigned)a->gprs[neg]==0x80000000u) a->cpsr.v=1; } if(n==3000000) printf("never ends "); int at=mTimingCurrentTime(&g->timing);
 for(int p=0;p<24;p++){ unsigned q=0; for(int j=0;j<56;j+=4){ unsigned x=k->busRead32(k,0x02008000+64*p+j); if(j==48) x>>=28; q=q*31+x; if(tr) printf("%08x ",x);} if(tr) printf("\n"); h=h*31+q; if(!tr) printf("%08x ",q);} (void)at; h=0;
 for(int j=0;j<16384;j++) h=h*31+k->busRead8(k,0x02000000+j)+k->busRead8(k,0x03000000+j);
 if(tr==2) for(int j=0;j<32768;j+=4) printf("M %x %08x\n",j<16384?0x02000000+j:0x03000000+j-16384,k->busRead32(k,j<16384?0x02000000+j:0x03000000+j-16384)); printf("%s %08x %d\n",strrchr(v[i],'/')+1,h,at); k->deinit(k);} }
