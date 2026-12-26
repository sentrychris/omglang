#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <mgba-util/vfs.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
static struct mCore*k; static unsigned w(unsigned a){return k->busRead32(k,a);}
int main(int c,char**v){ mLogSetDefaultLogger(&L); static unsigned char b[1<<20]; FILE*f=fopen(v[1],"rb"); int n=fread(b,1,sizeof b,f); unsigned sd=atoi(v[2]); for(int i=0;i<4;i++) b[0xA0+i]=sd>>(8*i);
 struct VFile*vf=VFileFromMemory(b,n); k=mCoreCreate(mPLATFORM_GBA); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); k->loadROM(k,vf); k->reset(k);
 for(int i=0;i<atoi(v[3]);i++) k->runFrame(k);
 n=w(0x02030000); printf("%d rounds\n",n); int last=n<256?n:256,bad=0;
 for(int i=0;i<last;i++){ unsigned r[8]; for(int j=0;j<8;j++) r[j]=w(0x02000000+32*i+4*j); if(r[0]!=r[1]||r[3]||r[7]){ if(++bad<6){ printf("%d",i); for(int j=0;j<8;j++) printf(" %u",r[j]); puts(""); } } }
 printf("%d bad, interrupts in the last: %u, depth %u\n",bad,w(0x02000000+32*(last-1)+8),w(0x02000000+32*(last-1)+24)); }
