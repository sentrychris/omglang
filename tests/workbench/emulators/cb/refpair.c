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
static void keys(struct side*s){ int f=s->frame; if(s->script[0]=='r'){ if(f==0) s->seed=atoi(s->script+1); if(f%8==0){ int b=rnd(s,20); if(b<8) GB_set_key_state(&s->gb,KEY[b],true); else for(int i=0;i<8;i++) GB_set_key_state(&s->gb,KEY[i],false); } return; }
  char b[2000]; strcpy(b,s->script); for(char*p=strtok(b,",");p;p=strtok(NULL,",")){ int at=atoi(p); char*q=strchr(p,':')+1; char*l=strchr(q,':'); *l++=0; int n=atoi(l); for(int i=0;i<8;i++){ char*z=strstr(q,NAME[i]); if(!z) continue; if(strlen(NAME[i])==1&&strcmp(q,NAME[i])) continue; if(at==f) GB_set_key_state(&s->gb,KEY[i],true); if(at+n==f) GB_set_key_state(&s->gb,KEY[i],false);} } }
static int lim(struct side*s){ return (70224+((s->gb.io_registers[GB_IO_LCDC]&0x80)?456:0))*2; }
static int st(struct side*s){ return (s->gb.io_registers[GB_IO_STAT]&3)==1&&(s->gb.io_registers[GB_IO_LCDC]&0x80); }
static int L[2];
static void begin(struct side*s){ keys(s); s->ft=0; s->hit=0; s->was=st(s); }
int main(int c,char**v){ int frames=atoi(v[3]); GB_random_set_enabled(false);
  for(int i=0;i<2;i++){ boot(&S[i],v[1+i]); S[i].script=v[5+i]; }
  for(int i=0;i<2;i++){ if(!getenv("NOCABLE")) GB_set_serial_transfer_bit_start_callback(&S[i].gb,bs); if(!getenv("NOCABLE")) GB_set_serial_transfer_bit_end_callback(&S[i].gb,be); begin(&S[i]); }
  while(S[0].frame<frames||S[1].frame<frames){ int k=S[0].t<=S[1].t?0:1; struct side*s=&S[k]; int n=GB_run(&s->gb); s->t+=n; s->ft+=n; int is=st(s); if(is&&!s->was&&s->ft>=912) s->hit=1; s->was=is;
    if(s->hit||s->ft>=lim(s)){ int off=!(s->gb.io_registers[GB_IO_LCDC]&0x80)||(!s->hit&&s->gb.frame_skip_state==GB_FRAMESKIP_LCD_TURNED_ON);
      char b[1000]; strcpy(b,v[7]); for(char*p=strtok(b,",");p;p=strtok(NULL,",")) if(atoi(p)==s->frame){ char o[300]; sprintf(o,"%s.%d.%d.ppm",v[4],k,s->frame); FILE*f=fopen(o,"wb"); fprintf(f,"P6\n160 144\n255\n"); for(int i=0;i<23040;i++){ uint32_t x=off?0xffffff:s->px[i]; fputc(x>>16,f);fputc(x>>8,f);fputc(x,f);} fclose(f);} 
      s->frame++; begin(s); } }
  printf("SameBoy: bits %d %d\n",S[0].bits,S[1].bits); }
