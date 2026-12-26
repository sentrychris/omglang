/* refpair ROM_A ROM_B FRAMES OUT script_a script_b shots : two SameBoys with a cable */
#define GB_INTERNAL
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <Core/gb.h>
#include <Core/random.h>
struct side { GB_gameboy_t gb; uint32_t px[256*224]; long t; int frame, was, hit; long ft; int off; const char*script; unsigned seed; int bits; bool bit; int cgb; } S[2];
static uint32_t enc(GB_gameboy_t*g,uint8_t r,uint8_t gg,uint8_t b){return r<<16|gg<<8|b;}
static void vb(GB_gameboy_t*g,GB_vblank_type_t t){}
static void nolog(GB_gameboy_t*g,const char*s,GB_log_attributes_t a){}
static struct side* me(GB_gameboy_t*g){ return g==&S[0].gb?&S[0]:&S[1]; }
static void bs(GB_gameboy_t*g,bool b){ me(g)->bit=b; me(g)->bits++; }
static bool be(GB_gameboy_t*g){ GB_gameboy_t*o=g==&S[0].gb?&S[1].gb:&S[0].gb; bool r=GB_serial_get_data_bit(o); GB_serial_set_data_bit(o,me(g)->bit); return r; }
static const int KEY[]={GB_KEY_RIGHT,GB_KEY_LEFT,GB_KEY_UP,GB_KEY_DOWN,GB_KEY_A,GB_KEY_B,GB_KEY_SELECT,GB_KEY_START};
static const char*NAME[]={"right","left","up","down","a","b","select","start"};
static unsigned rnd(struct side*s,int n){ s->seed=(s->seed*1103515245u+12345)&0x7FFFFFFF; return (s->seed>>8)%n; }
static void boot(struct side*s,char*rom){ GB_gameboy_t*gb=&s->gb; char p[300]; FILE*f=fopen(rom,"rb"); fseek(f,0x143,0); int cgb=s->cgb=(fgetc(f)&0x80)!=0; fclose(f);
  GB_init(gb,cgb?GB_MODEL_CGB_C:GB_MODEL_DMG_B); GB_set_log_callback(gb,nolog);
  sprintf(p,"/tmp/w/refs/sb/build/bin/BootROMs/%s_boot.bin",cgb?"cgb":"dmg"); if(GB_load_boot_rom(gb,p)||GB_load_rom(gb,rom)){puts("load");exit(1);}
  GB_set_rgb_encode_callback(gb,enc); GB_set_vblank_callback(gb,vb); GB_set_pixels_output(gb,s->px);
  GB_set_color_correction_mode(gb,GB_COLOR_CORRECTION_DISABLED); GB_set_palette(gb,&GB_PALETTE_GREY); GB_set_rtc_mode(gb,GB_RTC_MODE_ACCURATE); GB_set_turbo_mode(gb,true,true);
  while(!gb->boot_rom_finished) GB_run(gb); while(gb->pc!=0x100) GB_run(gb);
  int want=cgb?144:153, more=(cgb?168:400)/4, last;
  do { last=gb->io_registers[GB_IO_LY]; gb->pc=0xC800; GB_run(gb);} while(!(gb->io_registers[GB_IO_LY]==want&&last==want-1));
  while(more-->0){gb->pc=0xC800; GB_run(gb);} gb->pc=0x100; gb->io_registers[GB_IO_IF]=0xE1;
  memset(gb->hram,0,sizeof gb->hram); if(cgb)for(int i=0;i<48;i++)gb->hram[i]=gb->rom[0x104+i]; memset(gb->ram,0,gb->ram_size);
  GB_set_emulate_joypad_bouncing(gb,false); GB_set_allow_illegal_inputs(gb,true); gb->div_counter=cgb?0x1EA0:0xABCC; }

int main(int c,char**v){ GB_random_set_enabled(false); int count=atoi(v[2]); boot(&S[0],v[1]); GB_gameboy_t*gb=&S[0].gb; long t=0;
  while(gb->ram[0xFFF]!=0xAA && t<2L*70224*500) t+=GB_run(gb);
  if(gb->ram[0xFFF]!=0xAA) printf("!");
  if(count) for(int i=0;i<count;i++) printf("%02X ",gb->ram[i]);
  else { uint32_t seen[70000]; int n=0; unsigned sum=0; for(int i=0;i<23040;i++){ int k=0; while(k<n&&seen[k]!=S[0].px[i]) k++; if(k==n) seen[n++]=S[0].px[i]; sum=(sum*31+k+1)&0xFFFFFF; } printf("%u",sum);
    if(c>3){ FILE*f=fopen(v[3],"wb"); fprintf(f,"P6\n160 144\n255\n"); for(int i=0;i<23040;i++){ uint32_t x=S[0].px[i]; fputc(x>>16,f);fputc(x>>8,f);fputc(x,f);} fclose(f);} }
  puts(""); }
