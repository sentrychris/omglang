#include <malloc.h>
#include <stdio.h>
__attribute__((destructor)) static void f(void){ struct mallinfo2 m=mallinfo2(); fprintf(stderr,"in use %zu KB\n", m.uordblks>>10); }
