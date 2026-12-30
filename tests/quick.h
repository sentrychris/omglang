/* For programs of tests that go through gcc with -O0 (QUICK_C_FLAGS in tests/lib.sh), where it is asked what they do and not
 * how fast.
 *
 * Without optimising, gcc translates also the procs of a file that nobody calls, unless they are `inline`: 680 of the
 * runtime's, 0.6 of the 0.7 seconds that a small program takes. clang leaves them out by itself. */
#if defined(__GNUC__) && !defined(__clang__)
#define static static inline
#endif

/* On Windows the headers of the system take 0.5 seconds more. tests/run.sh lets gcc read this file once and keep what it
 * knows then (quick.h.gch). These are the first lines of src/runtime/omg_rt.h. If they are not the same some day, it only
 * takes longer; the suite spec goes without this file. */
#ifdef _WIN32
#define __USE_MINGW_ANSI_STDIO 1
#define WIN32_LEAN_AND_MEAN
#define __USE_MINGW_SETJMP_NON_SEH 1
#include <winsock2.h>
#include <ws2tcpip.h>
#include <windows.h>
#include <shellapi.h>
#include <io.h>
#include <fcntl.h>
#include <wchar.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include <setjmp.h>
#endif
