#include <mgba-util/vfs.h>
#include <stdio.h>
#include <stdbool.h>
bool GBAIsMB(struct VFile*);
int main(int c,char**v){ for(int i=1;i<c;i++){ struct VFile*f=VFileOpen(v[i],0); if(GBAIsMB(f)) puts(v[i]); f->close(f);} }
