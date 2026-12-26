#include <stdlib.h>
#include <stdio.h>
#include <string.h>
typedef unsigned char u8; typedef struct{unsigned t;unsigned short pc;u8 a,f,b,c,d,e,h,l,ly,dot;}R;
int main(int c,char**v){FILE*a=fopen(v[1],"rb"),*b=fopen(v[2],"rb");R x,y,hx[16],hy[16];int bad=0,tr=0;R sx[16],sy[16];long sn=0;long n=0;int skew=0,first=0;int lim=c>3?atoi(v[3]):3,shown=0;
 while(fread(&x,16,1,a)==1&&fread(&y,16,1,b)==1){hx[n&15]=x;hy[n&15]=y;n++;int s=(int)(x.t-y.t); if(bad>=1&&bad<8&&x.pc!=y.pc)bad=99;
  if(s!=skew&&shown<lim){printf("skew %d -> %d at insn %ld frame %.2f pc %04x ly %d/%d dot~%d\n",skew,s,n,y.t/140448.,x.pc,x.ly,y.ly,x.dot*4);skew=s;shown++;}
  if(!memcmp(&x.pc,&y.pc,10)){if(bad){tr++;if(tr<=2)printf("short difference at insn %ld frame %.2f pc %04x for %d\n",n,y.t/140448.,x.pc,bad);}bad=0;}
  else if(x.pc==y.pc&&bad<60){if(!bad++){memcpy(sx,hx,sizeof hx);memcpy(sy,hy,sizeof hy);sn=n;}}
  else {printf("DIFF insn %ld frame %.2f t %u (skew %d)\n",n,y.t/140448.,y.t,s);
   if(!bad)sn=n;else{memcpy(hx,sx,sizeof hx);memcpy(hy,sy,sizeof hy);printf("began %ld\n",sn);}
   for(long k=sn>10?sn-10:0;k<sn;k++){R*p=&hx[k&15],*q=&hy[k&15];printf("%04x af %02x%02x bc %02x%02x de %02x%02x hl %02x%02x ly %d.%d t %u | %04x af %02x%02x bc %02x%02x de %02x%02x hl %02x%02x ly %d t %u\n",p->pc,p->a,p->f,p->b,p->c,p->d,p->e,p->h,p->l,p->ly,p->dot*4,p->t,q->pc,q->a,q->f,q->b,q->c,q->d,q->e,q->h,q->l,q->ly,q->t);}
   return 0;}}
 printf("no difference in %ld insns, short %d\n",n,tr);}
