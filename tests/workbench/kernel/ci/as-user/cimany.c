#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <string.h>
#include <signal.h>
#include <grp.h>
#include <net/if.h>
#include <sys/ioctl.h>
#include <sys/socket.h>
#include <sys/mount.h>
#include <sys/prctl.h>
#include <sys/stat.h>
#include <sys/wait.h>
static void say(const char*p,const char*s){int f=open(p,O_WRONLY);if(f<0||write(f,s,strlen(s))<0)perror(p);close(f);}
// every program as the user of a CI machine starts it: uid 1001, oom_score_adj 500, ptrace_scope 1, timeout asks for SIGTERM
int main(int c,char**v){
  say("/proc/sys/kernel/yama/ptrace_scope","1\n");
  struct ifreq q; memset(&q,0,sizeof q); strcpy(q.ifr_name,"lo"); q.ifr_flags=IFF_UP|IFF_RUNNING; int k=socket(AF_INET,SOCK_DGRAM,0); if(ioctl(k,SIOCSIFFLAGS,&q)<0)perror("lo"); close(k);
  mkdir("/dev/pts",0755); mount("devpts","/dev/pts","devpts",0,"ptmxmode=0666,mode=0620,gid=5"); symlink("/proc/self/fd/0","/dev/stdin"); symlink("/proc/self/fd/1","/dev/stdout"); symlink("/proc/self/fd/2","/dev/stderr");
  for(int i=1;i<c;i++){
    char d[100],p[100],o[100]; snprintf(d,100,"/tmp/%s",v[i]); snprintf(p,100,"/bin/%s",v[i]); snprintf(o,100,"/tmp/%s.out",v[i]);
    mkdir(d,0755); chown(d,1001,1001);
    fflush(stdout);
    pid_t t=fork();
    if(!t){ // timeout
      setpgid(0,0); int f=open(o,O_CREAT|O_RDWR|O_TRUNC,0644); dup2(f,1); dup2(f,2); close(f);
      chdir(d); setgroups(0,0); setgid(1001); setuid(1001); prctl(PR_SET_DUMPABLE,1);
      say("/proc/self/oom_score_adj","500");
      pid_t q=fork(); if(!q){ prctl(PR_SET_PDEATHSIG,SIGTERM); execl(p,p,(char*)0); _exit(127);}
      int st; waitpid(q,&st,0); _exit(WIFEXITED(st)?WEXITSTATUS(st):99);
    }
    int st; waitpid(t,&st,0);
    printf("== %s %x\n",v[i],st); fflush(stdout);
    int f=open(o,O_RDONLY); char b[4096]; int n; while((n=read(f,b,4096))>0)write(1,b,n); close(f);
  }
  printf("== end\n"); return 0; }
