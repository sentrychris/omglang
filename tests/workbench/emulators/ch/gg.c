#include <stdio.h>
#include <stdlib.h>
#include <stdint.h>
#include <string.h>
#include <stdbool.h>
/* SameBoy's reading of codes (Core/cheats.c), printed */
static void imp(const char*cheat){ uint8_t dummy; if(strlen(cheat)==8&&cheat[3]!='-'){ uint8_t bank,value;uint16_t address; if(sscanf(cheat,"%02hhx%02hhx%04hx%c",&bank,&value,&address,&dummy)==3){ address=__builtin_bswap16(address); printf("%s S %04x %02x\n",cheat,address,value); return; } }
 const char*full=cheat; char st[10]={0}; for(unsigned i=0;i<9&&*cheat;i++){ st[i]=*(cheat++); while(*cheat=='-')cheat++; } st[7]=st[8]; st[8]=0; uint8_t o,v; uint16_t a;
 if(sscanf(st,"%02hhx%04hx%02hhx%c",&v,&a,&o,&dummy)==3){ a=(uint16_t)(a>>4)|(uint16_t)(a<<12); a^=0xF000; if(a>0x7FFF){printf("%s bad\n",full);return;} o=(uint8_t)(o>>2)|(uint8_t)(o<<6); o^=0xBA; printf("%s G %04x %02x %02x\n",full,a,v,o); return; }
 if(sscanf(st,"%02hhx%04hx%c",&v,&a,&dummy)==2){ a=(uint16_t)(a>>4)|(uint16_t)(a<<12); a^=0xF000; if(a>0x7FFF){printf("%s bad\n",full);return;} printf("%s G %04x %02x any\n",full,a,v); } }
int main(){ srand(5); char s[40]; for(int i=0;i<3000;i++){ int k=i%3; if(k==0)sprintf(s,"%03X-%03X-%03X",rand()&4095,rand()&4095,rand()&4095); else if(k==1)sprintf(s,"%03X-%03X",rand()&4095,rand()&4095); else sprintf(s,"01%02X%02X%02X",rand()&255,rand()&255,0xA0+rand()%0x40); imp(s);} }
