/* ref SEED COUNT OUT: random orders to the Super Game Boy, played by SameBoy. Each: the ROM, 160x144 dots of 15 bits, 256 bytes from C000 */
#define GB_INTERNAL
#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <Core/gb.h>
#include <Core/random.h>
static unsigned long long S; static unsigned R(unsigned n){ S=S*6364136223846793005ull+1442695040888963407ull; return (unsigned)(S>>33)%n; }
static int one(int p){return (int)R(100)<p;}
static uint32_t enc(GB_gameboy_t*g,uint8_t r,uint8_t gg,uint8_t b){return (r>>3)|(gg>>3)<<5|(b>>3)<<10;}
static void nolog(GB_gameboy_t*g,const char*s,GB_log_attributes_t a){ if(getenv("LOG"))fprintf(stderr,"%s",s); } static int vbl; static void vb(GB_gameboy_t*g,GB_vblank_type_t t){vbl++;}
static uint8_t base[32768],rom[32768],*p; static uint32_t px[256*224];
static void word(uint8_t*q,int v){q[0]=v;q[1]=v>>8;}
static void pack(int cmd){ uint8_t d[112]; memset(d,0,112); int n=1;
 for(int i=1;i<112;i++) d[i]=one(20)?R(256):0;
 if(cmd<4) for(int i=0;i<7;i++) word(d+1+2*i,R(65536));
 else if(cmd==4){ int c=1+R(18); d[1]=c; n=(2+6*c+15)/16; for(int i=0;i<c&&8+6*i<=112;i++){ uint8_t*q=d+2+6*i; q[0]=one(80)?R(8):R(256); q[1]=R(256); int a=R(20),b=R(20),e=R(18),f=R(18); if(a>b&&one(90)){int t=a;a=b;b=t;} if(e>f&&one(90)){int t=e;e=f;f=t;} q[2]=a;q[3]=e;q[4]=b;q[5]=f; if(one(5))q[2+R(4)]=R(256); } }
 else if(cmd==5){ int c=1+R(60); d[1]=c; n=(2+c+15)/16; for(int i=0;i<c;i++){ int h=R(2); d[2+i]=h<<7|R(4)<<5|R(h?18:20); } }
 else if(cmd==6){ d[1]=R(256); d[2]=one(90)?R(20):R(256); }
 else if(cmd==7){ d[1]=one(97)?R(20):R(256); d[2]=one(97)?R(18):R(256); int c=1+R(one(50)?360:40); word(d+3,c); d[5]=R(2); n=(6+(c+3)/4+15)/16; for(int i=6;i<112;i++)d[i]=R(256); }
 else if(cmd==0x0A){ for(int i=0;i<4;i++)word(d+1+2*i,R(512)); d[9]=R(256); }
 else if(cmd==0x11) d[1]=(int[]){0,1,3}[R(3)];
 else if(cmd==0x16) d[1]=one(95)?R(45)|R(2)<<6:R(256);
 else if(cmd==0x17) d[1]=R(4);
 if(n>7)n=7; d[0]=cmd<<3|n; *p++=1; *p++=n; memcpy(p,d,16*n); p+=16*n; }
static void waitn(int n){*p++=2;*p++=n;}
int main(int c,char**v){ int seed=atoi(v[1]),cnt=atoi(v[2]); FILE*f=fopen(v[3],"wb"); FILE*b=fopen("base.gb","rb"); fread(base,1,32768,b); fclose(b);
 for(int n=seed;n<seed+cnt;n++){ S=n*7919ull+12345; for(int i=0;i<5;i++)R(2); memcpy(rom,base,32768); 
  { static const uint8_t logo[]={0xCE,0xED,0x66,0x66,0xCC,0x0D,0x00,0x0B,0x03,0x73,0x00,0x83}; memcpy(rom+0x104,logo,12); int s=0; for(int i=0x134;i<0x14D;i++)s=s-rom[i]-1; rom[0x14D]=s; }
  for(int i=0x4000;i<0x8000;i++)rom[i]=R(256); if(one(50))for(int i=0x6000;i<0x8000;i++)rom[i]=i&1?rom[i-1]:rom[i]&R(256);
  /* page 0, 1: tiles, one of them empty; 2, 3: places and palettes */
  { int plain=one(70); for(int pg=0;pg<2;pg++) for(int t=0;t<128;t++) if(t==0||one(15)) memset(rom+0x4000+pg*4096+t*32,0,32);
    for(int pg=2;pg<4;pg++) for(int i=0;i<1024;i++){ int x=i%32,y=i/32,w=x>=6&&x<26&&y>=5&&y<23; int v=R(65536); if(!one(4))v&=~0x300; if(w&&plain&&!one(3))v=v&0xFC00; word(rom+0x4000+pg*4096+2*i,v);} }
  p=rom+0x1000; pack(0); waitn(1); if(one(50)){pack(1);waitn(1);}
  int m=1+R(3);
  for(int i=0;i<m;i++){ int k=one(90)?R(4):4;
    for(int j=0;j<2;j++) if(one(85)){ *p++=3;*p++=one(90)?j:R(4); pack(0x13); p[-15]=one(90)?j:R(256); waitn(5+R(4)); }
    *p++=3;*p++=2+R(2); pack(0x14); waitn(115); if(one(30)){pack(R(4));waitn(1);} }
  if(one(30)){ *p++=3;*p++=R(2); pack(0x13); waitn(6); }
  if(one(60)){ *p++=3;*p++=R(4); waitn(2);} if(one(40)){pack(R(4));waitn(1);} if(one(20)){pack(0x17);waitn(1);}
  waitn(5); *p++=0;
  char rp[100]; sprintf(rp,"%s.gb",v[3]); FILE*g=fopen(rp,"wb"); fwrite(rom,1,32768,g); fclose(g);
  GB_gameboy_t gb; memset(&gb,0,sizeof gb); GB_random_set_enabled(false); GB_init(&gb,GB_MODEL_SGB_NTSC); GB_set_log_callback(&gb,nolog); if(GB_load_boot_rom(&gb,"/tmp/w/refs/sb/build/bin/BootROMs/sgb_boot.bin"))return 1; GB_load_rom(&gb,rp);
  GB_set_rgb_encode_callback(&gb,enc); GB_set_vblank_callback(&gb,vb); GB_set_pixels_output(&gb,px); GB_set_color_correction_mode(&gb,GB_COLOR_CORRECTION_DISABLED); GB_set_border_mode(&gb,GB_BORDER_ALWAYS); GB_set_turbo_mode(&gb,true,true);
  gb.sgb->intro_animation=GB_SGB_INTRO_ANIMATION_LENGTH; while(gb.pc!=0x100) GB_run(&gb); if(n==seed)fprintf(stderr,"at 100h: af %04x bc %04x de %04x hl %04x disabled %d\n",gb.af,gb.bc,gb.de,gb.hl,gb.sgb->disable_commands);
  int done=0; vbl=0; while(done<6&&vbl<3000){ int was=vbl; if(done==4)for(int i=0;i<57344;i++)px[i]=0xFFFFFFFF; GB_run(&gb); if(vbl!=was&&gb.pc>=DONE&&gb.pc<=DONE+2)done++; }
  if(vbl>=3000)fprintf(stderr,"%d: never done, pc %04x\n",n,gb.pc);
  fwrite(rom,1,32768,f); uint8_t out[114688]; for(int i=0;i<57344;i++){ if(px[i]==0xFFFFFFFF)px[i]=gb.sgb->effective_palettes[0]&0x7FFF;out[2*i]=px[i];out[2*i+1]=px[i]>>8;} fwrite(out,1,114688,f); fwrite(gb.ram,1,256,f); GB_free(&gb); }
 fclose(f); return 0; }
