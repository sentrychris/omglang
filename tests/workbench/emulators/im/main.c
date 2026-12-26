typedef unsigned u32; typedef unsigned short u16; typedef unsigned char u8;
#define R16(a) (*(volatile u16*)(a))
#define R32(a) (*(volatile u32*)(a))
extern u32 call(u32*); extern void irq(void);
volatile u32 nest, count, deep, wrong; 
#define F(n) extern void a##n(void); extern void t##n(void);
F(2)F(4)F(5)F(6)F(7)F(8)F(9)F(10)F(11)F(12)F(14)F(15)F(16)F(17)F(18)F(19)F(20)F(21)F(22)F(23)F(24)
static u32 rs; static u32 rnd(void){ rs^=rs<<13; rs^=rs>>17; rs^=rs<<5; return rs; }
static u8 src[256] __attribute__((aligned(4))), dst[1100] __attribute__((aligned(4)));
static u8 isrc[64] __attribute__((aligned(4))), idst[3][80] __attribute__((aligned(4)));
extern u32 div2(u32,u32);
/* what an interrupt does: calls of its own, with results that are known */
__attribute__((section(".iwram"),noinline)) void onirq(u32 which){
  u32 me=nest-1; u32 r[5]; count++; if(which==2) return; if(me>deep) deep=me;
  switch((count+which)&3){
  case 0: r[0]=1000003; r[1]=97; r[2]=0; r[3]=0; r[4]=(u32)a6; call(r); if(r[0]!=10309||r[1]!=30) wrong++; break;
  case 1: r[0]=(u32)isrc; r[1]=(u32)idst[me]; r[2]=32; r[3]=0; r[4]=(u32)t11; call(r); for(int i=0;i<64;i++) if(idst[me][i]!=isrc[i]) wrong++; break;
  case 2: r[0]=123456789; r[1]=r[2]=r[3]=0; r[4]=(u32)a8; call(r); if(r[0]!=11111) wrong++; break;
  case 3: break;
  }
}
static u32 hash(u32 h,u32 v){ return (h^v)*16777619u; }
static void lz(void){ /* random stream of 200 bytes */
  int n=200,p=4,o=0; src[0]=0x10; src[1]=n; src[2]=src[3]=0;
  while(o<n){ int f=p++; src[f]=0; for(int b=7;b>=0&&o<n;b--){ if(o>4&&(rnd()&1)&&p<250){ int l=3+(rnd()&15),d=1+rnd()%(o-1); if(d<2)d=2; src[f]|=1<<b; src[p++]=((l-3)<<4)|((d-1)>>8); src[p++]=d-1; o+=l;} else src[p++]=rnd(), o++; } if(p>240) { src[1]=o<n?o:n; break; } } }
int run(u32 seed,int on,u32*out){
  R16(0x04000208)=0; R16(0x04000202)=0xFFFF; count=deep=0; rs=seed;
  R32(0x03007FFC)=(u32)irq;
  R16(0x04000102)=0; R16(0x04000106)=0;
  if(on){ R16(0x04000004)=0x38|(rnd()%228)<<8; R16(0x04000100)=-(2500+rnd()%9000); R16(0x04000102)=0xC0; R16(0x04000104)=-(3000+rnd()%6000); R16(0x04000106)=0xC0;
    R16(0x04000200)=on; R16(0x04000208)=1; }
  else { R16(0x04000004)=8; R16(0x04000200)=1; R16(0x04000208)=1; rnd();rnd();rnd(); }
  u32 h=2166136261u;
  for(int i=0;i<60;i++){
    u32 r[5]={rnd(),rnd(),0,0,0}; int th=rnd()&1; int len=0; u32 k=rnd()%14; u32 keep=0;
    for(int j=0;j<1100;j++) dst[j]=0x5A;
    #define G(n) r[4]=(u32)(th?t##n:a##n)
    switch(k){
    case 0: r[0]=(int)rnd()>>(rnd()&15); r[1]=(int)rnd()>>(rnd()&31); if(!r[1])r[1]=1; G(6); break;
    case 1: r[1]=(int)rnd()>>(rnd()&15); r[0]=(int)rnd()>>(rnd()&31); if(!r[0])r[0]=1; G(7); break;
    case 2: r[0]=rnd()>>(rnd()&31); G(8); keep=1; break;
    case 3: r[0]=(int)rnd()>>17; G(9); keep=1; break;
    case 4: r[0]=(int)rnd()>>17; r[1]=(int)rnd()>>17; G(10); keep=1; break;
    case 5: for(int j=0;j<256;j++) src[j]=rnd(); r[0]=(u32)src; r[1]=(u32)dst; r[2]=(1+rnd()%60)|(rnd()&1)<<26|(rnd()&1)<<24; G(11); keep=2; len=256; break;
    case 6: for(int j=0;j<256;j++) src[j]=rnd(); r[0]=(u32)src; r[1]=(u32)dst; r[2]=(1+rnd()%60)|(rnd()&1)<<24; G(12); keep=2; len=256; break;
    case 7: lz(); r[0]=(u32)src; r[1]=(u32)dst; G(17); keep=2; len=256; break;
    case 8: lz(); r[0]=(u32)src; r[1]=(u32)dst; G(18); keep=2; len=256; break;
    case 9: { int n=200,p=4,o=0; src[0]=0x30; src[1]=n; src[2]=src[3]=0; while(o<n&&p<250){ int l=rnd()&15; if(rnd()&1){ src[p++]=0x80|l; src[p++]=rnd(); o+=l+3; } else { src[p++]=l; for(int j=0;j<=l;j++) src[p++]=rnd(); o+=l+1; } } src[1]=o<n?o:n; r[0]=(u32)src; r[1]=(u32)dst; if(rnd()&1) G(20); else G(21); keep=2; len=256; } break;
    case 10: { u16*s=(u16*)src; int n=1+rnd()%8; for(int j=0;j<32;j++) s[j]=rnd(); r[0]=(u32)src; r[1]=(u32)dst; r[2]=n; r[3]=2+(rnd()&6); G(15); keep=2; len=256; } break;
    case 11: { for(int j=4;j<256;j++) src[j]=rnd(); src[0]=0x81; src[1]=180; src[2]=src[3]=0; r[0]=(u32)src; r[1]=(u32)dst; G(22); keep=2; len=256; } break;
    case 12: { for(int j=0;j<256;j++) src[j]=rnd(); u32 sw=1<<(rnd()&3); src[0]=32; src[1]=0; src[2]=sw; src[3]=sw<<(rnd()&1); if(src[3]>8)src[3]=8; *(u32*)(src+4)=rnd()&0x8000000F; r[0]=(u32)src+8; r[1]=(u32)dst; r[2]=(u32)src; G(16); keep=2; len=128; } break;
    case 13: r[0]=1; r[1]=1; G(5); keep=3; break;
    }
    u32 bad=call(r);
    if(bad){ out[1]|=bad<<8; out[2]=k; out[3]=i; }
    if(keep==0){ h=hash(h,r[0]); h=hash(h,r[1]); h=hash(h,r[3]); }
    if(keep==1) h=hash(h,r[0]);
    for(int j=0;j<len;j+=4) h=hash(h,*(u32*)(dst+j));
  }
  R16(0x04000208)=0; out[0]=h; return count;
}
int main(void){
  for(int i=0;i<64;i++) isrc[i]=i*7+3;
  u32 *res=(u32*)0x02000000; u32 seed=*(u32*)0x080000A0; int n=0;
  R32(0x02030000)=0;
  for(int i=0;;i++){
    u32 a[4]={0},b[4]={0};
    run(seed+i*7919+1,0,a);
    int c=run(seed+i*7919+1,i&1?0x0B:0x03,b);
    res[8*(i&255)+0]=a[0]; res[8*(i&255)+1]=b[0]; res[8*(i&255)+2]=c; res[8*(i&255)+3]=a[1]|b[1]; res[8*(i&255)+4]=b[2]; res[8*(i&255)+5]=b[3]; res[8*(i&255)+6]=deep; res[8*(i&255)+7]=wrong;
    R32(0x02030000)=i+1;
  }
}
void *memcpy(void*d,const void*s,u32 n){ u8*a=d; const u8*b=s; while(n--) *a++=*b++; return d; }
void *memset(void*d,int c,u32 n){ u8*a=d; while(n--) *a++=c; return d; }
void __aeabi_memcpy(void*d,const void*s,u32 n){ memcpy(d,s,n);} void __aeabi_memcpy4(void*d,const void*s,u32 n){ memcpy(d,s,n);}
void __aeabi_memclr(void*d,u32 n){memset(d,0,n);} void __aeabi_memclr4(void*d,u32 n){memset(d,0,n);} void __aeabi_memset(void*d,u32 n,int c){memset(d,c,n);} void __aeabi_memset4(void*d,u32 n,int c){memset(d,c,n);}
u32 dv(u32 a,u32 b,u32*m){ u32 q=0,r=0; for(int i=31;i>=0;i--){ r=r<<1|(a>>i&1); if(r>=b){ r-=b; q|=1u<<i; } } *m=r; return q; }
u32 __aeabi_uidiv(u32 a,u32 b){ u32 m; return dv(a,b,&m); }
__attribute__((naked)) void __aeabi_uidivmod(void){ __asm__("push {r2,lr}\n mov r2, sp\n sub sp,sp,#4\n mov r2,sp\n bl dv\n pop {r1}\n pop {r2,lr}\n bx lr"); }
