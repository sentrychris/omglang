/* Plays a GB/GBC ROM in SameBoy with the frames and buttons of run_rom.omg. */
#define GB_INTERNAL
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <Core/gb.h>
#include <Core/random.h>
static GB_gameboy_t gb; static uint32_t px[256*224]; static int hit;
static uint32_t enc(GB_gameboy_t*g,uint8_t r,uint8_t gg,uint8_t b){(void)g;return r<<16|gg<<8|b;}
static void vb(GB_gameboy_t*g,GB_vblank_type_t t){(void)g;(void)t;}
static const int PAT[]={3,0,0,3,0,4,0,7,0,5,1,6,0,8,4,0,3,9,4,0};
static const int MAP[]={GB_KEY_A,GB_KEY_B,GB_KEY_SELECT,GB_KEY_START,GB_KEY_RIGHT,GB_KEY_LEFT,GB_KEY_UP,GB_KEY_DOWN};
static FILE*au; static void smp(GB_gameboy_t*g,GB_sample_t*s){(void)g; fwrite(s,4,1,au);}
static void nolog(GB_gameboy_t*g,const char*s,GB_log_attributes_t a){(void)g;(void)s;(void)a;}
static FILE*dvf; static long tot; static unsigned char dvb[16*4096]; static int dvn;
static void ex(GB_gameboy_t*g,uint16_t pc,uint8_t op){ (void)op; static long t0=-1; long t=tot+g->cycles_since_run+g->pending_cycles; if(t0<0)t0=t; t-=t0; unsigned char*p=dvb+dvn;
 p[0]=t;p[1]=t>>8;p[2]=t>>16;p[3]=t>>24;p[4]=pc;p[5]=pc>>8;p[6]=g->a;p[7]=g->f&0xf0;p[8]=g->b;p[9]=g->c;p[10]=g->d;p[11]=g->e;p[12]=g->h;p[13]=g->l;p[14]=g->current_line;{int cl=g->cycles_for_line; p[15]=(cl<0?0:cl>1023?1023:cl)>>2;} dvn+=16; if(dvn==sizeof dvb){fwrite(dvb,1,dvn,dvf);dvn=0;} }
int main(int c,char**v){
  int frames=atoi(v[2]),play=0,cgb,info=0; char*dir="/tmp/w/refs/sb/build/bin/BootROMs/"; char p[300];
  FILE*f=fopen(v[1],"rb"); if(!f)return 1; fseek(f,0x143,0); cgb=(fgetc(f)&0x80)!=0; fclose(f);
  for(int k=3;k<c;k++){ if(!strcmp(v[k],"--play"))play=1; if(!strcmp(v[k],"--info"))info=1; if(!strcmp(v[k],"--dmg"))cgb=0; if(!strcmp(v[k],"--cgb"))cgb=1; if(!strcmp(v[k],"--audio"))au=fopen(v[k+1],"wb");}
  GB_random_set_enabled(getenv("RND")!=NULL);
  GB_init(&gb,cgb?GB_MODEL_CGB_C:GB_MODEL_DMG_B);
  GB_set_log_callback(&gb,nolog);
  sprintf(p,"%s%s_boot.bin",dir,cgb?"cgb":"dmg"); if(GB_load_boot_rom(&gb,p)){puts("boot");return 1;}
  if(GB_load_rom(&gb,v[1])){puts("rom");return 1;}
  GB_set_rgb_encode_callback(&gb,enc); GB_set_vblank_callback(&gb,vb); GB_set_pixels_output(&gb,px);
  GB_set_color_correction_mode(&gb,GB_COLOR_CORRECTION_DISABLED); GB_set_palette(&gb,&GB_PALETTE_GREY);
  GB_set_rtc_mode(&gb,GB_RTC_MODE_ACCURATE); GB_set_turbo_mode(&gb,true,true);
  if(au){GB_set_sample_rate(&gb,44100); GB_apu_set_sample_callback(&gb,smp); GB_set_highpass_filter_mode(&gb,GB_HIGHPASS_ACCURATE);}
  long boot=0; while(!gb.boot_rom_finished && boot<200000000) boot+=GB_run(&gb);
  while(gb.pc!=0x100) boot+=GB_run(&gb);
  if(info) printf("boot %ld div %04x ly %d state %d cycles %d a %02x f %02x bc %04x de %04x hl %04x\n",boot,gb.div_counter,gb.io_registers[GB_IO_LY],gb.display_state,gb.display_cycles,gb.a,gb.f,gb.bc,gb.de,gb.hl);
  { int d=getenv("PPUD")?atoi(getenv("PPUD")):0, want=cgb?144:153, more=(cgb?168:400)/4+d, last;
    do { last=gb.io_registers[GB_IO_LY]; gb.pc=0xC800; GB_run(&gb);} while(!(gb.io_registers[GB_IO_LY]==want&&last==want-1));
    while(more-->0){gb.pc=0xC800; GB_run(&gb);} gb.pc=0x100; gb.io_registers[GB_IO_IF]=0xE1; }
  memset(gb.hram,0,sizeof gb.hram); if(cgb)for(int i=0;i<48;i++)gb.hram[i]=gb.rom[0x104+i]; memset(gb.ram,0,gb.ram_size);
  GB_set_emulate_joypad_bouncing(&gb,false);
  gb.div_counter=(cgb?0x1EA0:0xABCC)+(getenv("DIVD")?atoi(getenv("DIVD")):0);
 GB_apu_run(&gb,true); fprintf(stderr,"on %d divd %d skip %d lf %d align %d act %d%d%d%d vol %d cdn %d clk %d lock %d should %d idx %d scd %d len %d len_en %d plen %d ctr %x ctrcd %d lfsr %x sweepcd %d addend %d shadow %d comp %d wen %d wlen %d n12 %x n13 %x n14 %x n10 %x n11 %x nr50 %x nr51 %x\n",gb.apu.global_enable,gb.apu.div_divider,gb.apu.skip_div_event,gb.apu.lf_div,gb.apu.noise_channel.alignment,gb.apu.is_active[0],gb.apu.is_active[1],gb.apu.is_active[2],gb.apu.is_active[3],gb.apu.square_channels[0].current_volume,gb.apu.square_channels[0].volume_countdown,gb.apu.square_channels[0].envelope_clock.clock,gb.apu.square_channels[0].envelope_clock.locked,gb.apu.square_channels[0].envelope_clock.should_lock,gb.apu.square_channels[0].current_sample_index,gb.apu.square_channels[0].sample_countdown,gb.apu.square_channels[0].sample_length,gb.apu.square_channels[0].length_enabled,gb.apu.square_channels[0].pulse_length,gb.apu.noise_channel.counter,gb.apu.noise_channel.counter_countdown,gb.apu.noise_channel.lfsr,gb.apu.square_sweep_countdown,gb.apu.sweep_length_addend,gb.apu.shadow_sweep_sample_length,gb.apu.channel1_completed_addend,gb.apu.wave_channel.enable,gb.apu.wave_channel.pulse_length,gb.io_registers[0x12],gb.io_registers[0x13],gb.io_registers[0x14],gb.io_registers[0x10],gb.io_registers[0x11],gb.io_registers[0x24],gb.io_registers[0x25]);
  dvf=fopen(v[c-1],"wb"); GB_set_execution_callback(&gb,ex);
  int held=-1;
  for(int n=0;n<frames;n++){
    int b=-1; if(play&&n>=60&&n%24<8) b=PAT[(n/24)%20];
    if(b!=held){ if(held>=0&&held<8)GB_set_key_state(&gb,MAP[held],false); if(b>=0&&b<8)GB_set_key_state(&gb,MAP[b],true); held=b; }
    long t=0; int was=(gb.io_registers[GB_IO_STAT]&3)==1&&(gb.io_registers[GB_IO_LCDC]&0x80); hit=0;
    while(t<(70224+((gb.io_registers[GB_IO_LCDC]&0x80)?456:0))*2&&!hit){ int q=GB_run(&gb); t+=q; tot+=q; int is=(gb.io_registers[GB_IO_STAT]&3)==1&&(gb.io_registers[GB_IO_LCDC]&0x80); if(is&&!was&&t>=912)hit=1; was=is; }
    int off=!(gb.io_registers[GB_IO_LCDC]&0x80)||(!hit&&gb.frame_skip_state==GB_FRAMESKIP_LCD_TURNED_ON);
    for(int k=3;k<c;k++) if(!strcmp(v[k],"--shot")&&atoi(v[k+1])==n+1){ FILE*o=fopen(v[k+2],"wb"); fprintf(o,"P6\n160 144\n255\n");
      for(int i=0;i<23040;i++){ uint32_t x=off?0xffffff:px[i]; fputc(x>>16,o);fputc(x>>8,o);fputc(x,o);} fclose(o);}
  }
  if(info) printf("pc %04x\n",gb.pc);
  fwrite(dvb,1,dvn,dvf); return 0;}
