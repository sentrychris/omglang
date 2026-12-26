#include <stdlib.h>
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
#include <unistd.h>
#include <sys/wait.h>
static int lo,hi; static void smp2(GB_gameboy_t*g,GB_sample_t*s){(void)g; if(s->left<lo)lo=s->left; if(s->left>hi)hi=s->left;}
static char ser[4000]; static int sern;
static void sbyte(GB_gameboy_t*g,bool b){ static int v,n; (void)g; v=v<<1|b; if(++n==8){ v&=255; if(sern<3900){ if(v>=32&&v<127)ser[sern++]=v; else if(v==10)ser[sern++]=' ';} n=0; v=0;} }
static bool sin1(GB_gameboy_t*g){(void)g;return 1;}
static void start(unsigned char*rom,int romn,int cgb){ char*dir="/tmp/w/refs/sb/build/bin/BootROMs/"; char p[300];
  GB_random_set_enabled(getenv("RND")!=NULL);
  GB_init(&gb,cgb?GB_MODEL_CGB_C:GB_MODEL_DMG_B);
  GB_set_log_callback(&gb,nolog);
  sprintf(p,"%s%s_boot.bin",dir,cgb?"cgb":"dmg"); if(GB_load_boot_rom(&gb,p)){puts("boot");exit(1);}
  GB_load_rom_from_buffer(&gb,rom,romn);
  GB_set_rgb_encode_callback(&gb,enc); GB_set_vblank_callback(&gb,vb); GB_set_pixels_output(&gb,px);
  GB_set_color_correction_mode(&gb,GB_COLOR_CORRECTION_DISABLED); GB_set_palette(&gb,&GB_PALETTE_GREY);
  GB_set_rtc_mode(&gb,GB_RTC_MODE_ACCURATE); GB_set_turbo_mode(&gb,true,true);
  GB_set_sample_rate(&gb,44100); GB_apu_set_sample_callback(&gb,smp2); GB_set_highpass_filter_mode(&gb,GB_HIGHPASS_OFF);
  long boot=0; while(!gb.boot_rom_finished && boot<200000000) boot+=GB_run(&gb);
  while(gb.pc!=0x100) boot+=GB_run(&gb);
  { int d=getenv("PPUD")?atoi(getenv("PPUD")):0, want=cgb?144:153, more=(cgb?168:400)/4+d, last;
    do { last=gb.io_registers[GB_IO_LY]; gb.pc=0xC800; GB_run(&gb);} while(!(gb.io_registers[GB_IO_LY]==want&&last==want-1));
    while(more-->0){gb.pc=0xC800; GB_run(&gb);} gb.pc=0x100; gb.io_registers[GB_IO_IF]=0xE1; }
  gb.div_counter=(cgb?0x1EA0:0xABCC)+(getenv("DIVD")?atoi(getenv("DIVD")):0);
  GB_set_serial_transfer_bit_start_callback(&gb,sbyte); GB_set_serial_transfer_bit_end_callback(&gb,sin1);
}
static int rd(int a){ return GB_safe_read_memory(&gb,a); }
static void job(char*path,int n,int dmg,char*ppm,char*keys){
  FILE*f=fopen(path,"rb"); fseek(f,0,2); int z=ftell(f); rewind(f); unsigned char*rom=malloc(z); fread(rom,1,z,f); fclose(f);
  if(dmg==1)rom[0x143]=0; if(dmg==2)rom[0x143]=0x80; start(rom,z,(rom[0x143]&0x80)!=0);
  const char*ver="none"; int i=0;
  while(i<n){ if(*keys){ int k=(i-60)/20; if(i>=60&&k<(int)strlen(keys)){ int b=keys[k]=='D'?GB_KEY_DOWN:GB_KEY_A; if((i-60)%20==0)GB_set_key_state(&gb,b,true); if((i-60)%20==5)GB_set_key_state(&gb,b,false);} }
    long t=0; int was=(gb.io_registers[GB_IO_STAT]&3)==1&&(gb.io_registers[GB_IO_LCDC]&0x80),hit=0; lo=99999;hi=-99999;
    while(t<70224*2&&!hit){ t+=GB_run(&gb); int is=(gb.io_registers[GB_IO_STAT]&3)==1&&(gb.io_registers[GB_IO_LCDC]&0x80); if(is&&!was&&t>=912)hit=1; was=is; }
    i++;
    if(!*keys&&i%4==0){ if(gb.bc==0x0305&&gb.de==0x080d&&gb.hl==0x1522)ver="pass"; else if(gb.bc==0x4242&&gb.de==0x4242&&gb.hl==0x4242)ver="fail"; if(*ver!='n'&&!*ppm)break; } }
  int off=!(gb.io_registers[GB_IO_LCDC]&0x80); if(off)for(int k=0;k<23040;k++)px[k]=0xffffff;
  printf("%s;%s;%d;%s;",path,ver,rd(0xff82),ser);
  if(rd(0xA001)==0xDE&&rd(0xA002)==0xB0){ printf("[%d] ",rd(0xA000)); for(int a=0xA004;a<0xA400&&rd(a);a++){int c=rd(a); if(c>=32&&c<127)putchar(c); else if(c==10)putchar(' ');} }
  putchar(';');
  if(!strcmp(ppm,"tiles")){ for(int t=0;t<16;t++)for(int y=0;y<8;y++){int v=0;for(int x=0;x<8;x++)v=v*2+((px[y*160+t*8+x]&255)<128); printf("%d,",v);} printf("%d",hi-lo); }
  else if(*ppm){ FILE*o=fopen(ppm,"wb"); fprintf(o,"P6\n160 144\n255\n"); for(int k=0;k<23040;k++){fputc(px[k]>>16,o);fputc(px[k]>>8,o);fputc(px[k],o);} fclose(o);}
  putchar('\n'); }
int main(int c,char**v){ FILE*f=fopen(v[1],"r"); char l[2000];
  while(fgets(l,2000,f)){ l[strcspn(l,"\n")]=0; if(!*l)continue; char*p[5]={"","","","",""}; char*q=l; for(int i=0;i<5&&q;i++)p[i]=strsep(&q,";");
    fflush(stdout); pid_t k=fork(); if(!k){ alarm(60); job(p[0],atoi(p[1]),atoi(p[2]),p[3],p[4]); fflush(stdout); _exit(0);} int st; waitpid(k,&st,0); if(st)printf("%s;crash;0;;;\n",p[0]); }
  return 0; }
