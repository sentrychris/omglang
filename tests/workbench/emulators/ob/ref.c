#include <mgba/flags.h>
#include <mgba/core/core.h>
#include <mgba/core/log.h>
#include <mgba/gba/core.h>
#include <mgba-util/vfs.h>
#include <stdio.h>
#include <stdlib.h>
static void nolog(struct mLogger*l,int c,enum mLogLevel v,const char*f,va_list a){}
static struct mLogger lg={.log=nolog};
int main(int n,char**v){ mLogSetDefaultLogger(&lg);
 for(int i=1;i<n;i++){ struct mCore*c=GBACoreCreate(); c->init(c); mCoreInitConfig(c,NULL); static color_t b[256*256]; c->setVideoBuffer(c,b,256);
  mCoreLoadFile(c,v[i]); struct mCoreOptions o={.skipBios=true}; mCoreConfigLoadDefaults(&c->config,&o); c->loadConfig(c,&c->config); c->reset(c); int f=0; for(;f<600&&!c->busRead32(c,0x03000008);f++) c->runFrame(c);
  printf("%s: %d pictures, value %x after %d turns\n",v[i],f,c->busRead32(c,0x03000000),c->busRead32(c,0x03000004)); } }
