/* What makes Windows grow a stack that a program has made itself? grow.exe VARIANT */
#include <windows.h>
#include <stdio.h>
#include <stdint.h>
#include <stdlib.h>
static char *teb;
uint64_t old_sp, new_sp; static int depth_kb;
static void say(const char *s) { DWORD n; WriteFile(GetStdHandle(STD_OUTPUT_HANDLE), s, (DWORD)strlen(s), &n, NULL); }
static LONG CALLBACK seen(EXCEPTION_POINTERS *e) {
    static char b[300];
    snprintf(b, sizeof b, "   exception %08lx at rip %p, address %p, rsp %p; teb limit %p dealloc %p base %p\r\n", e->ExceptionRecord->ExceptionCode,
        (void *)e->ContextRecord->Rip, (void *)(e->ExceptionRecord->NumberParameters > 1 ? e->ExceptionRecord->ExceptionInformation[1] : 0), (void *)e->ContextRecord->Rsp,
        *(void **)(teb + 16), *(void **)(teb + 5240), *(void **)(teb + 8));
    say(b);
    ExitProcess(9);
}
static __attribute__((noinline)) int deep(int n) { volatile char some[200]; some[0] = (char)n; return n == 0 ? some[0] : deep(n - 1) + some[0] * 0 + 1; }
__attribute__((used)) void body(void) { int r = deep(depth_kb * 1024 / 256); char b[200]; snprintf(b, sizeof b, "   %d calls deep, StackLimit now %p\r\n", r, *(void **)(teb + 16)); say(b); }
static __attribute__((noinline, naked)) void go(void) {
    __asm__("push %rbp; push %rbx; push %rdi; push %rsi; push %r12; push %r13; push %r14; push %r15;"
            "mov %rsp, old_sp(%rip); mov new_sp(%rip), %rsp; sub $32, %rsp; call body; mov old_sp(%rip), %rsp;"
            "pop %r15; pop %r14; pop %r13; pop %r12; pop %rsi; pop %rdi; pop %rbx; pop %rbp; ret");
}
static void regions(char *low, char *top) {
    MEMORY_BASIC_INFORMATION m; char b[200];
    for (char *at = low; at < top && VirtualQuery(at, &m, sizeof m); at = (char *)m.BaseAddress + m.RegionSize) {
        snprintf(b, sizeof b, "     %p %8lu KB state %lx protect %lx, allocated at %p as %lx\r\n", m.BaseAddress, (unsigned long)(m.RegionSize / 1024), m.State, m.Protect, m.AllocationBase, m.AllocationProtect);
        say(b);
    }
}
static LPVOID home;
static VOID CALLBACK in_fiber(LPVOID x) {
    char b[200];
    char *low = *(char **)(teb + 5240), *top = *(char **)(teb + 8);
    snprintf(b, sizeof b, "   a fiber of the system: dealloc %p limit %p base %p guaranteed %lu\r\n", low, *(void **)(teb + 16), top, *(ULONG *)(teb + 5960)); say(b);
    regions(low, top); body(); regions(low, top);
    SwitchToFiber(home);
}
static char *l_low;
static LONG CALLBACK own_growth(EXCEPTION_POINTERS *e) {
    if (e->ExceptionRecord->ExceptionCode != 0x80000001) return EXCEPTION_CONTINUE_SEARCH;
    char *at = (char *)(e->ExceptionRecord->ExceptionInformation[1] & ~(uintptr_t)4095);
    /* [at] was the guard; 64 KB below it are there already. */
    char *next = at - 65536;
    if (!VirtualAlloc(next - 65536, 65536, MEM_COMMIT, PAGE_READWRITE)) return EXCEPTION_CONTINUE_SEARCH;
    DWORD o; VirtualProtect(next, 4096, PAGE_READWRITE | PAGE_GUARD, &o);
    return EXCEPTION_CONTINUE_EXECUTION;
}
int main(int argc, char **argv) {
    if (argv[1][0] == 'K') {
        depth_kb = atoi(argv[2]);
        __asm__("mov %%gs:0x30, %0" : "=r"(teb));
        AddVectoredExceptionHandler(1, seen);
        say("K\r\n");
        regions(*(char **)(teb + 5240), *(char **)(teb + 8));
        home = ConvertThreadToFiber(NULL);
        SwitchToFiber(CreateFiberEx(16384, 1 << 20, 0, in_fiber, NULL));
        say("   back\r\n");
        return 0;
    }
    char v = argv[1][0]; depth_kb = atoi(argv[2]); char b[400];
    __asm__("mov %%gs:0x30, %0" : "=r"(teb));
    AddVectoredExceptionHandler(1, v == 'L' ? own_growth : seen);
    size_t size = 1 << 20, ready = 16384, guard = 4096; int n = 8, which = 7;
    void *hint = (void *)((uintptr_t)17592186044416);
    if (v == 'B') guard = 3 * 4096;
    if (v == 'C') { n = 1; which = 0; }
    if (v == 'D') hint = NULL;
    if (v == 'E') { hint = NULL; n = 1; which = 0; }
    if (v == 'F') which = 0;
    if (v == 'N' || v == 'O') guard = 3 * 4096;
    if (v == 'O' || v == 'Q') { n = 1; which = 0; }
    if (v == 'G') { hint = NULL; n = 1; which = 0; guard = 3 * 4096; }
    char *p = VirtualAlloc(hint, size * n, MEM_RESERVE, PAGE_READWRITE);
    char *low = p + which * size, *top = low + size;
    VirtualAlloc(top - ready, ready, MEM_COMMIT, PAGE_READWRITE);
    if (v == 'H') { VirtualAlloc(top - ready - guard, guard, MEM_COMMIT, PAGE_READWRITE); DWORD o; VirtualProtect(top - ready - guard, guard, PAGE_READWRITE | PAGE_GUARD, &o); }
    else VirtualAlloc(top - ready - guard, guard, MEM_COMMIT, PAGE_READWRITE | PAGE_GUARD);
    if (v == 'I') VirtualAlloc(top - 65536, 65536, MEM_COMMIT, PAGE_READWRITE);
    if (v == 'L') { VirtualAlloc(top - 131072, 131072, MEM_COMMIT, PAGE_READWRITE); DWORD o; VirtualProtect(top - 65536, 4096, PAGE_READWRITE | PAGE_GUARD, &o); }
    snprintf(b, sizeof b, "%c %d KB: main dealloc %p limit %p base %p guaranteed %lu; new %p to %p\r\n", v, depth_kb, *(void **)(teb + 5240), *(void **)(teb + 16), *(void **)(teb + 8),
        *(ULONG *)(teb + 5960), low, top);
    say(b);
    void *a = *(void **)(teb + 5240), *l = *(void **)(teb + 16), *e = *(void **)(teb + 8);
    *(void **)(teb + 5240) = low; *(void **)(teb + 16) = top - ready; *(void **)(teb + 8) = top;
    if (v == 'J') *(void **)(teb + 5240) = p;
    if (v == 'L') { *(void **)(teb + 5240) = top - 4096; *(void **)(teb + 16) = low; }
    ULONG g = *(ULONG *)(teb + 5960);
    if (v == 'N' || v == 'O' || v == 'P' || v == 'Q') *(ULONG *)(teb + 5960) = 4096;
    if (v == 'M') *(ULONG *)(teb + 5960) = 0;
    regions(low, top);
    new_sp = (uint64_t)top - 64;
    go();
    regions(low, top);
    *(void **)(teb + 5240) = a; *(void **)(teb + 16) = l; *(void **)(teb + 8) = e; *(ULONG *)(teb + 5960) = g;
    say("   back\r\n");
    return 0;
}
