#define _GNU_SOURCE
#include <unistd.h>
#include <stdlib.h>
#include <sys/stat.h>
#include <sys/syscall.h>
static void wait_(void){ struct stat s; const char*f=getenv("SLOW_ON"); if(f && stat(f,&s)==0){ usleep(atoi(getenv("SLOW_MS"))*1000);} }
int fdatasync(int fd){ wait_(); return syscall(SYS_fdatasync,fd); }
int fsync(int fd){ wait_(); return syscall(SYS_fsync,fd); }
