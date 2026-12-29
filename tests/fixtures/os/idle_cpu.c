/* What a notebook's processor has to save power (Intel, 11th generation, as in the first
 * laptop), for QEMU 9.2 without KVM: depths of MWAIT, a choice of speeds (HWP), and counters
 * for heat, energy and how long everything slept. For trying tools/os/kernel/idle.omg: QEMU's own
 * processors have none of it, and their MWAIT only gives way when there are several.
 *
 * It is not a model of how much power a processor uses. The figures only follow what the
 * kernel does, so that one can see whether it did it.
 *
 * To build it in: copy this file to target/i386/tcg/sysemu/, and
 *   - in misc_helper.c, #include it behind the other includes; begin helper_mwait after its
 *     checks with  if (idle_cpu_on()) { idle_cpu_sleeps(env, next_eip_addend); }
 *     and helper_rdmsr and helper_wrmsr, before their switch, with
 *       if (idle_cpu_on() && idle_cpu_rdmsr(env, GETPC())) { return; }
 *       if (idle_cpu_on() && idle_cpu_wrmsr(env, val, GETPC())) { return; }
 *   - in seg_helper.c, x86_cpu_exec_halt, before it returns true:  idle_cpu_wakes(env);
 *   - in cpu.c, cpu_x86_cpuid, behind its switch:  idle_cpu_cpuid(index, eax, ebx, ecx, edx);
 * It is on when the environment has OMG_IDLE_CPU, with
 *   -cpu max,vendor=GenuineIntel,family=6,model=140,-hypervisor
 */
#include "qemu/timer.h"

#define IDLE_MSRS 0x800
static struct {
    int64_t since, slept, start, clock;         /* ns; clock: TSC cycles while awake, times speed */
    unsigned hint, ask;
} idle_cpu[64];
static uint64_t idle_depth[16], idle_hwp_on;
static int idle_said;

bool idle_cpu_on(void)
{
    static int on = -1;
    if (on < 0) { on = getenv("OMG_IDLE_CPU") != NULL; }
    return on;
}

static int64_t idle_now(void) { return qemu_clock_get_ns(QEMU_CLOCK_VIRTUAL); }

void idle_cpu_cpuid(uint32_t index, uint32_t *eax, uint32_t *ebx, uint32_t *ecx, uint32_t *edx)
{
    if (!idle_cpu_on()) { return; }
    if (index == 5) { *eax = *ebx = 64; *ecx = 3; *edx = 0x11121020; }
    if (index == 6) { *eax = 0x7f7; *ebx = 2; *ecx = 9; *edx = 0; }
    if (index == 0x80000007) { *edx |= 0x100; }
}

/* Of the speed that was asked for: 4.2 GHz with 0, 0.4 GHz with 255, 2.4 as the TSC. */
static int idle_ratio(unsigned ask)
{
    int low = ask & 255, high = ask >> 8 & 255, wish = ask >> 24 & 255;
    return ask == 0 ? 24 : high - (high - low) * wish / 255;
}

static void idle_run(int n, int64_t now)
{
    /* What it was awake since the last time, with the speed of now. */
    int64_t awake = now - idle_cpu[n].start - idle_cpu[n].slept;
    static int64_t before[64];
    idle_cpu[n].clock += (awake - before[n]) * idle_ratio(idle_cpu[n].ask) / 24;
    before[n] = awake;
}

G_NORETURN static void idle_cpu_sleeps(CPUX86State *env, int next_eip_addend)
{
    CPUState *cs = env_cpu(env);
    int n = cs->cpu_index;
    unsigned hint = env->regs[R_EAX], c = ((hint >> 4) + 1) & 15;

    if (c > 7 || !(0x11121020 >> (c * 4) & 15)) {
        fprintf(stderr, "idle_cpu: core %d asks for a depth that is not there: 0x%x\n", n, hint);
    }
    if (!(idle_said >> n & 1) && hint > 1) {
        idle_said |= 1 << n;
        fprintf(stderr, "idle_cpu: core %d sleeps with 0x%x\n", n, hint);
    }
    idle_cpu[n].hint = hint;
    idle_cpu[n].since = idle_now();
    env->eip += next_eip_addend;
    helper_hlt(env);
}

void idle_cpu_wakes(CPUX86State *env)
{
    int n = env_cpu(env)->cpu_index;
    int64_t took;
    if (!idle_cpu_on() || !idle_cpu[n].since) { return; }
    took = idle_now() - idle_cpu[n].since;
    idle_cpu[n].since = 0;
    idle_cpu[n].slept += took;
    /* All of the chip as deep as its first core: near enough. */
    if (n == 0) { idle_depth[(idle_cpu[n].hint >> 4) & 15] += took * 24 / 10; }
}

static bool idle_cpu_rdmsr(CPUX86State *env, uintptr_t ra)
{
    int n = env_cpu(env)->cpu_index;
    int64_t now = idle_now(), awake = now - idle_cpu[n].start - idle_cpu[n].slept;
    uint64_t val;
    switch ((uint32_t)env->regs[R_ECX]) {
    case 0xE7: val = awake * 24 / 10; break;
    case 0xE8: idle_run(n, now); val = idle_cpu[n].clock * 24 / 10; break;
    case 0x198: val = idle_ratio(idle_cpu[n].ask) << 8; break;
    case 0x1A2: val = 100 << 16; break;
    /* The more it does, the hotter: 40 to 90 degrees. */
    case 0x19C: case 0x1B1: val = 0x88000000 | (60 - 50 * awake / (now + 1)) << 16; break;
    case 0x606: val = 0xA0E03; break;
    /* 1 W always, and 4 W for each core that is awake. */
    case 0x611: {
        int64_t all = now;
        for (int i = 0; i < 64; i++) { if (i < 4) { all += 4 * (now - idle_cpu[i].slept); } }
        val = (uint32_t)(all / 61035);
        break;
    }
    case 0x60D: val = 0; break;
    case 0x3F9: val = idle_depth[2]; break;
    case 0x3FA: val = idle_depth[3]; break;
    case 0x630: val = idle_depth[4]; break;
    case 0x631: val = idle_depth[5]; break;
    case 0x632: val = idle_depth[6]; break;
    case 0x770: val = idle_hwp_on; break;
    case 0x771: if (!idle_hwp_on) { goto none; } val = 0x0410182a; break;
    case 0x774: if (!idle_hwp_on) { goto none; } val = idle_cpu[n].ask; break;
    case 0x3F8: none:
        fprintf(stderr, "idle_cpu: core %d reads what is not there: 0x%x\n", n, (uint32_t)env->regs[R_ECX]);
        raise_exception_err_ra(env, EXCP0D_GPF, 0, ra);
    default: return false;
    }
    env->regs[R_EAX] = (uint32_t)val;
    env->regs[R_EDX] = val >> 32;
    return true;
}

static bool idle_cpu_wrmsr(CPUX86State *env, uint64_t val, uintptr_t ra)
{
    int n = env_cpu(env)->cpu_index;
    switch ((uint32_t)env->regs[R_ECX]) {
    case 0x770: idle_hwp_on |= val & 1; return true;
    case 0x773: return true;
    case 0x774:
        if (!idle_hwp_on || (val & 255) > (val >> 8 & 255) || (val >> 8 & 255) > 42) {
            fprintf(stderr, "idle_cpu: core %d asks for a wrong speed: 0x%llx\n", n, (unsigned long long)val);
            raise_exception_err_ra(env, EXCP0D_GPF, 0, ra);
        }
        idle_run(n, idle_now());
        if (idle_cpu[n].ask != val) {
            fprintf(stderr, "idle_cpu: core %d is to run with 0x%llx\n", n, (unsigned long long)val);
        }
        idle_cpu[n].ask = val;
        return true;
    }
    return false;
}
