/* Plays a ROM in mGBA (libretro) with the same buttons as tests/gb/run_rom.omg. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdarg.h>
#include <stdint.h>
#include <stdbool.h>
#include <dlfcn.h>
struct info{const char*path;const void*data;size_t size;const char*meta;};
static uint32_t buf[256*256]; static unsigned W,H; static int fmt=0; static int held=-1; static FILE*au;
static const char*sysdir="/tmp/w/sys";
static void vlog(int l,const char*f,...){(void)l;(void)f; if(getenv("REFLOG")){va_list a;va_start(a,f);vfprintf(stderr,f,a);va_end(a);}}
struct var{const char*k;const char*v;};
static bool env(unsigned c,void*d){
  switch(c&0xffff){case 10: fmt=*(int*)d;return true; case 9: case 31: *(const char**)d=sysdir;return true;
  case 27: *(void**)d=(void*)vlog;return true;
  case 15:{struct var*v=d; v->v=NULL; if(!strcmp(v->k,"mgba_use_bios"))v->v="OFF"; else if(!strcmp(v->k,"mgba_skip_bios"))v->v="ON"; else if(!strcmp(v->k,"mgba_idle_optimization"))v->v="Don't Remove"; else if(!strcmp(v->k,"mgba_color_correction"))v->v="OFF"; else if(!strcmp(v->k,"mgba_gb_model")&&getenv("REFMODEL"))v->v=getenv("REFMODEL"); return v->v!=NULL;}
  case 17: *(bool*)d=false; return true; case 3: *(bool*)d=true; return true;} return false;}
static void video(const void*d,unsigned w,unsigned h,size_t p){ if(!d)return; W=w;H=h; for(unsigned y=0;y<h;y++){ const uint8_t*r=(const uint8_t*)d+y*p; for(unsigned x=0;x<w;x++){ uint32_t c; if(fmt==1) c=((const uint32_t*)r)[x]&0xffffff; else {unsigned v=((const uint16_t*)r)[x]; if(fmt==2){unsigned R=v>>11,G=(v>>6)&31,B=v&31; c=((R<<3|R>>2)<<16)|((G<<3|G>>2)<<8)|(B<<3|B>>2);} else {unsigned R=(v>>10)&31,G=(v>>5)&31,B=v&31; c=((R<<3|R>>2)<<16)|((G<<3|G>>2)<<8)|(B<<3|B>>2);}} buf[y*w+x]=c;}}}
static void asmp(int16_t l,int16_t r){int16_t b[2]={l,r}; if(au)fwrite(b,2,2,au);}
static size_t abatch(const int16_t*d,size_t n){if(au)fwrite(d,4,n,au);return n;}
static void poll(void){}
static int PATTERN[]={3,0,0,3,0,4,0,7,0,5,1,6,0,8,4,0,3,9,4,0};
/* retro ids: B0 Y1 SEL2 START3 UP4 DOWN5 LEFT6 RIGHT7 A8 X9 L10 R11 ; ours: A B Sel Start R L U D Rsh Lsh */
static int MAP[]={8,0,2,3,7,6,4,5,11,10};
static int G,T; /* 30 frames, G x down, A, 30 frames, T x down, A, 30 frames, A */
static int key(int n){ n-=30; if(n<0)return -1; if(n<8*G) return n%8<3?7:-1; n-=8*G; if(n<8) return n<3?0:-1; n-=38; if(n<0)return -1;
 if(n<8*T) return n%8<3?7:-1; n-=8*T; if(n<8) return n<3?0:-1; n-=38; if(n<0) return -1; if(n<8) return n<3?0:-1; return -1;}
static int16_t input(unsigned port,unsigned dev,unsigned idx,unsigned id){ if(port||dev!=1)return 0; if(id==256){return held<0?0:(1<<MAP[held]);} return held>=0&&MAP[held]==(int)id;}
int main(int c,char**v){
  void*h=dlopen("/usr/lib/x86_64-linux-gnu/libretro/mgba_libretro.so",RTLD_NOW); if(!h){puts(dlerror());return 1;}
#define S(n) dlsym(h,#n)
  ((void(*)(void*))S(retro_set_environment))(env); ((void(*)(void*))S(retro_set_video_refresh))(video); ((void(*)(void*))S(retro_set_audio_sample))(asmp);
  ((void(*)(void*))S(retro_set_audio_sample_batch))(abatch); ((void(*)(void*))S(retro_set_input_poll))(poll); ((void(*)(void*))S(retro_set_input_state))(input);
  ((void(*)(void))S(retro_init))();
  FILE*f=fopen(v[1],"rb"); fseek(f,0,2); long n=ftell(f); rewind(f); char*d=malloc(n); fread(d,1,n,f); fclose(f);
  struct info i={v[1],d,n,NULL}; if(!((bool(*)(struct info*))S(retro_load_game))(&i)){puts("load failed");return 1;}
  ((void(*)(unsigned,unsigned))S(retro_set_controller_port_device))(0,1);
  G=atoi(getenv("G"));T=atoi(getenv("T")); int frames=atoi(v[2]),play=0; 
  for(int k=3;k<c;k++) {if(!strcmp(v[k],"--play"))play=1; if(!strcmp(v[k],"--audio"))au=fopen(v[k+1],"wb");}
  void(*run)(void)=S(retro_run);
  for(int n2=0;n2<frames;n2++){ held=key(n2); if(play&&n2>=60&&n2%24<8) held=PATTERN[(n2/24)%20]; run();
    for(int k=3;k<c;k++) if(!strcmp(v[k],"--shot")&&atoi(v[k+1])==n2+1){FILE*o=fopen(v[k+2],"wb");fprintf(o,"P6\n%u %u\n255\n",W,H);for(unsigned p=0;p<W*H;p++){fputc(buf[p]>>16,o);fputc(buf[p]>>8,o);fputc(buf[p],o);}fclose(o);} }
  for(int k=3;k<c;k++) if(!strcmp(v[k],"--sram")){ void*m=((void*(*)(unsigned))S(retro_get_memory_data))(0); size_t z=((size_t(*)(unsigned))S(retro_get_memory_size))(0); FILE*o=fopen(v[k+1],"wb"); if(m)fwrite(m,1,z,o); fclose(o);}
  return 0;}
