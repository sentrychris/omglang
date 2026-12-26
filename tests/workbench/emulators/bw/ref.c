#include <mgba/flags.h>
#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/gba/core.h>
#include <mgba-util/vfs.h>
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger lg={.log=nolog};
int main(int n,char**v){ mLogSetDefaultLogger(&lg);
 for(int i=1;i<n;i++){ struct mCore*c=GBACoreCreate(); c->init(c); mCoreInitConfig(c,NULL); static color_t b[256*256]; c->setVideoBuffer(c,b,256);
  mCoreLoadFile(c,v[i]); struct mCoreOptions o={.skipBios=true}; mCoreConfigLoadDefaults(&c->config,&o); c->loadConfig(c,&c->config); c->reset(c); for(int f=0;f<60;f++) c->runFrame(c); char nm[64]; FILE*q=fopen("names","r"); for(int k=0;fgets(nm,64,q);k++){ nm[strcspn(nm,"\n")]=0; printf("%s:",nm); for(int j=0;j<7;j++) printf(" %x",c->busRead32(c,0x03000000+k*32+j*4)); puts(""); } printf("done %d\n",c->busRead32(c,0x03007000)); } }
