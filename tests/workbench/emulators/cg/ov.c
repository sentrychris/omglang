#include <mgba/internal/gba/overrides.h>
#include <mgba/internal/gba/savedata.h>
#include <mgba/internal/gba/cart/gpio.h>
#include <stdio.h>
int main(){ const char*A="0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"; const char*S[]={"none","sram","f64","f128","ee","ee512","sram512"};
 for(int i=0;i<36*36*36*36;i++){ struct GBACartridgeOverride o={{0}}; int k=i; for(int j=3;j>=0;j--){o.id[j]=A[k%36];k/=36;}
  if(GBAOverrideFind(0,&o)) printf("%.4s %s hw=%x\n",o.id,o.savetype<0?"auto":S[o.savetype],o.hardware&0xffff); } }
