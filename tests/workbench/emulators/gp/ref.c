/* ref SEED COUNT KIND OUT: random GB (d) or GBC (c) pictures by SameBoy. Each: 16 registers, 128 of palettes, 160 of OAM, 16384 of VRAM,
   1440 of changes from line to line (10 a line), 160x144 dots of 15 bits */
#define GB_INTERNAL
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <Core/gb.h>
#include <Core/random.h>
static unsigned long long S; static unsigned R(unsigned n){ S=S*6364136223846793005ull+1442695040888963407ull; return (unsigned)(S>>33)%n; }
static int one(int p){return (int)R(100)<p;}
static uint32_t enc(GB_gameboy_t*g,uint8_t r,uint8_t gg,uint8_t b){return (r>>3)|(gg>>3)<<5|(b>>3)<<10;}
static void nolog(GB_gameboy_t*g,const char*s,GB_log_attributes_t a){} static void vb(GB_gameboy_t*g,GB_vblank_type_t t){}
static uint8_t rom[32768],reg[16],pal[128],oam[160],vr[16384],ch[1440]; static uint32_t px[256*224];
static int W(uint8_t*p,int at,...){return 0;}
int main(int c,char**v){ int seed=atoi(v[1]),cnt=atoi(v[2]); const char*k=v[3]; int cgb=!strchr(k,'d'); FILE*f=fopen(v[4],"wb");
 /* the program: each line waits for the blank and takes ten bytes: five registers and their values */
 int raster=strchr(k,'r')!=0; memset(rom,0,sizeof rom); static const uint8_t logo[4]={0xCE,0xED,0x66,0x66}; memcpy(rom+0x104,logo,4); rom[0x143]=cgb?0xC0:0; rom[0x100]=0xC3; rom[0x101]=0x50; rom[0x102]=1;
 if(!raster){ uint8_t p[]={0x18,0xFE}; memcpy(rom+0x150,p,2);} else {
  /* di; vblank: ld hl,C000; ld sp? ; line loop: wait LY==0..; */
  uint8_t p[]={0xF3, /* start: */ 0xF0,0x44,0xFE,0x90,0x20,0xFA, /* wait for line 144 */ 0x21,0x00,0xC0, /* hl=C000 */ 0x06,0x90, /* b=144 */
   0xF0,0x44,0xB7,0x20,0xFB, /* wait line 0 */
   /* loop: */ 0xF0,0x41,0xE6,0x03,0xFE,0x03,0x20,0xF8, /* mode 3 */ 0xF0,0x41,0xE6,0x03,0x20,0xFA, /* mode 0 */
   0x2A,0x4F,0x2A,0xE2, 0x2A,0x4F,0x2A,0xE2, 0x2A,0x4F,0x2A,0xE2, /* ld a,(hl+); ld c,a; ld a,(hl+); ld (ff00+c),a */
   0x23,0x23,0x23,0x23, 0x05,0x20,0xE1-4+0, 0x18,0xCD };
  int n=sizeof p, loop=17; p[n-3]=(uint8_t)(loop-(n-2)); p[n-1]=(uint8_t)(1-n); memcpy(rom+0x150,p,n); }
 char rp[300]; sprintf(rp,"%s.gb",v[4]); FILE*g=fopen(rp,"wb"); fwrite(rom,1,32768,g); fclose(g);
 for(int n=seed;n<seed+cnt;n++){ S=n*7919ull+12345; for(int i=0;i<5;i++)R(2); static GB_gameboy_t gb; if(n==seed)memset(&gb,0,sizeof gb); GB_random_set_enabled(false);
  memset(reg,0,16); reg[0]=0x80|R(128); if(one(70))reg[0]|=3; reg[1]=R(256); reg[2]=R(256); reg[3]=one(80)?R(150):R(256); reg[4]=one(80)?R(170):R(256); if(strchr(k,'0'))reg[4]=0; if(strchr(k,'7'))reg[4]=R(8); if(strchr(k,'0')||strchr(k,'7'))reg[0]|=0x20; else if(strchr(k,'q')&&reg[4]==0)reg[4]=7; reg[5]=R(256);reg[6]=R(256);reg[7]=R(256);
  if(strchr(k,'n'))reg[0]&=~0x20;
  for(int i=0;i<64;i++){ int x=R(0x8000); pal[2*i]=x;pal[2*i+1]=x>>8; }
  int many=one(30); for(int i=0;i<40;i++){ oam[4*i]=many?R(24)+60:R(160); oam[4*i+1]=one(90)?R(168):R(256); if(one(20)&&i)oam[4*i+1]=oam[4*i-3]; oam[4*i+2]=R(256); oam[4*i+3]=R(256); if(strchr(k,'s'))oam[4*i]=0; }
  int st=R(3); for(int i=0;i<16384;i++){ int x=R(256); if(st==1&&one(40))x=0; if(st==2&&(i&0x1FFF)<0x1800)x=(i&1)?vr[i-1]:(R(3)?R(2)*255:0); vr[i]=x; } if(!cgb)memset(vr+8192,0,8192);
  static const uint8_t what[]={0x42,0x43,0x4A,0x4B,0x40,0x47,0x48,0x49}; for(int y=0;y<144;y++)for(int i=0;i<5;i++){ int w=what[R(cgb?5:8)],x=R(256); if(one(50)){w=0x43;x=reg[2];} if(w==0x40)x|=0x80; if(w==0x40&&one(60))x=reg[0]; ch[10*y+2*i]=w; ch[10*y+2*i+1]=x; }
  static GB_gameboy_t snap; static uint8_t sr[32768]; if(n==seed){
  GB_init(&gb,cgb?GB_MODEL_CGB_C:GB_MODEL_DMG_B); GB_set_log_callback(&gb,nolog); char p[200]; sprintf(p,"/tmp/w/refs/sb/build/bin/BootROMs/%s_boot.bin",cgb?"cgb":"dmg"); if(GB_load_boot_rom(&gb,p))return 1; GB_load_rom(&gb,rp);
  GB_set_rgb_encode_callback(&gb,enc); GB_set_vblank_callback(&gb,vb); GB_set_pixels_output(&gb,px); GB_set_color_correction_mode(&gb,GB_COLOR_CORRECTION_DISABLED); GB_set_palette(&gb,&GB_PALETTE_GREY); GB_set_turbo_mode(&gb,true,true);
  while(gb.pc!=0x100) GB_run(&gb);
  memcpy(&snap,&gb,sizeof gb); memcpy(sr,gb.ram,gb.ram_size); } else { memcpy(&gb,&snap,sizeof gb); memcpy(gb.ram,sr,gb.ram_size); }
  GB_write_memory(&gb,0xFF40,0); for(int i=0;i<100;i++)GB_run(&gb);
  memcpy(gb.vram,vr,cgb?16384:8192); memcpy(gb.oam,oam,160); for(int i=0;i<1440;i++)GB_write_memory(&gb,0xC000+i,ch[i]);
  if(cgb){ for(int i=0;i<64;i++){ GB_write_memory(&gb,0xFF68,i); GB_write_memory(&gb,0xFF69,pal[i]); GB_write_memory(&gb,0xFF6A,i); GB_write_memory(&gb,0xFF6B,pal[64+i]); } }
  static const int at[]={0x40,0x42,0x43,0x4A,0x4B,0x47,0x48,0x49}; for(int i=1;i<8;i++)GB_write_memory(&gb,0xFF00+at[i],reg[i]); GB_write_memory(&gb,0xFF40,reg[0]);
  int frames=0,was=0; while(frames<(raster?6:4)){ GB_run(&gb); int is=(gb.io_registers[GB_IO_STAT]&3)==1; if(is&&!was)frames++; was=is; }
  uint8_t out[46080]; for(int i=0;i<23040;i++){out[2*i]=px[i];out[2*i+1]=px[i]>>8;} fwrite(reg,1,16,f);fwrite(pal,1,128,f);fwrite(oam,1,160,f);fwrite(vr,1,16384,f);fwrite(ch,1,1440,f);fwrite(out,1,46080,f);  }
 fclose(f); return 0; }
