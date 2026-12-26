#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <fcntl.h>
#include <string.h>
#include <sys/mount.h>
#include <sys/stat.h>
#include <sys/wait.h>
#include <sys/reboot.h>
extern char**environ;
int main(int c,char**v){
  if(getpid()!=1)return 1;
  mkdir("/proc",0755);mkdir("/tmp",01777);chmod("/tmp",01777);
  if(access("/proc/self",0)){ mount("p","/proc","proc",0,0); mkdir("/sys",0755); mount("s","/sys","sysfs",0,0); mount("d","/dev","devtmpfs",0,0); mkdir("/dev/shm",01777); mount("t","/dev/shm","tmpfs",0,0); mkdir("/dev/mqueue",01777); mount("q","/dev/mqueue","mqueue",0,0); mount("t","/tmp","tmpfs",0,0); symlink("/proc/self/fd","/dev/fd"); }
  else mkdir("/dev/shm",01777);
  setenv("PATH","/usr/bin:/bin:/usr/sbin:/sbin",1);setenv("HOME","/tmp",1);setenv("LC_ALL","C",1);setenv("TZ","UTC",1);setenv("TERM","dumb",1);
  chdir("/tmp");
  char cmd[512]=""; int f=open("/cmd",O_RDONLY); int n=read(f,cmd,511); cmd[n>0?n:0]=0; cmd[strcspn(cmd,"\n")]=0; close(f);
  char*a[32];int k=0; for(char*w=strtok(cmd," ");w&&k<31;w=strtok(0," "))a[k++]=w; a[k]=0;
  pid_t p=fork(); if(!p){ setsid(); execvp(a[0],a); perror("exec"); _exit(1);} 
  int st; pid_t r; while((r=wait(&st))!=p)if(r<0)break;
  printf("ended with %d\n",st); fflush(stdout); sync(); sleep(1); reboot(RB_POWER_OFF); for(;;)pause(); }
