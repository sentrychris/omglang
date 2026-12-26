#define GB_INTERNAL
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <Core/gb.h>
#include <Core/random.h>
static GB_gameboy_t gb; static uint32_t px[256*224];
static uint32_t enc(GB_gameboy_t*g,uint8_t r,uint8_t gg,uint8_t b){return 0;}
static void nolog(GB_gameboy_t*g,const char*s,GB_log_attributes_t a){}
int main(int c,char**v){ char p[300],o; int a,b; GB_random_set_enabled(false);
 GB_init(&gb,GB_MODEL_DMG_B); GB_set_log_callback(&gb,nolog); sprintf(p,"%s.gb",v[1]); GB_load_rom(&gb,p); GB_set_rgb_encode_callback(&gb,enc); GB_set_pixels_output(&gb,px); GB_set_rtc_mode(&gb,GB_RTC_MODE_ACCURATE); GB_set_turbo_mode(&gb,true,true);
 gb.boot_rom_finished=true; sprintf(p,"%s.ops",v[1]); FILE*f=fopen(p,"r"); char l[99];
 while(fgets(l,99,f)){ if(sscanf(l,"%c %d %d",&o,&a,&b)<2)continue;
  if(o=='w')GB_write_memory(&gb,a,b); else if(o=='r'){ gb.data_bus=0xFF; gb.data_bus_decay_countdown=100000; printf("%02x\n",GB_read_memory(&gb,a)); }
  else { long n=(long)a*2; while(n>0){int s=n>=16?8:n/2; GB_advance_cycles(&gb,s); n-=s*2;} } }
 return 0;}
