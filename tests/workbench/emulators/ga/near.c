/* near A B WINDOW : for each picture of A the closest picture of B within WINDOW pictures; prints how many have one that is the same, and the others in runs */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <fcntl.h>
#include <sys/mman.h>
#include <sys/stat.h>
#define N 38400
static int far1(unsigned a,unsigned b){ for(int s=0;s<15;s+=5){int d=(int)(a>>s&31)-(int)(b>>s&31); if(d>1||d<-1)return 1;} return 0; }
static int diff(unsigned short*a,unsigned short*b,int lim){ if(!memcmp(a,b,N*2))return 0; int n=0; for(int i=0;i<N;i++) if(a[i]!=b[i]&&far1(a[i],b[i])&&++n>=lim)return n; return n; }
static unsigned short*map(char*p,int*n){int f=open(p,0);struct stat s;fstat(f,&s);*n=s.st_size/(N*2);return mmap(0,s.st_size,1,2,f,0);}
int main(int c,char**v){ int na,nb,w=atoi(v[3]); unsigned short*a=map(v[1],&na),*b=map(v[2],&nb); int same=0,at=0,from=-1,run=0,shift=0,kmin=0,kmax=0; char out[4000]="";int worst=0,wf=0,runs=0;
 for(int f=0;f<na;f++){ int best=1<<30,bk=0; for(int j=0;j<=2*w;j++){ int k=shift+(j&1?-(j+1)/2:j/2); if(abs(k)>w||f+k<0||f+k>=nb)continue; int d=diff(a+N*(long)f,b+N*(long)(f+k),best); if(d<best){best=d;bk=k; if(!d)break;} }
  if(!best){ same++; shift=bk; if(bk<kmin)kmin=bk; if(bk>kmax)kmax=bk; }
  if(best&&from<0){from=f;worst=0;} if(best&&best>worst){worst=best;wf=f;}
  if(from>=0&&(!best||f==na-1)){ runs++; if(strlen(out)<300)sprintf(out+strlen(out)," %d-%d(%d at %d)",from,best?f:f-1,worst,wf); from=-1; } }
 printf("%d of %d, shift %d to %d, %d runs:%s\n",same,na,kmin,kmax,runs,out); return 0; }
