#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/core/config.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger L={.log=nolog};
int main(int c,char**v){ mLogSetDefaultLogger(&L); struct mCore*k=mCoreFind(v[1]); k->init(k); mCoreInitConfig(k,NULL); mCoreConfigSetDefaultIntValue(&k->config,"skipBios",1);
 static uint32_t px[240*160]; k->setVideoBuffer(k,px,240); mCoreLoadFile(k,v[1]); k->reset(k);
 k->busWrite32(k,0x03007FFC,0x08000080); k->busWrite16(k,0x04000200,8); k->busWrite16(k,0x04000208,1);
 for(int i=0;i<atoi(v[2]);i++) k->step(k);
 for(int i=0;i<atoi(v[3]);i++) printf("%d ",k->busRead16(k,0x03000000+2*i)); puts(""); }
