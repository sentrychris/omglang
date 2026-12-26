r('proc exec_swi(swi_num, cur_pc, is_thumb) {\n','proc exec_swi(swi_num, cur_pc, is_thumb) {\n    if tlog { emit "swi " + swi_num + " " + hex(cur_pc) + " @" + cpu_cyc }\n')
r('proc timer_write_ctrl(t, val) {\n','proc timer_write_ctrl(t, val) {\n    if tlog { emit "tmr " + t + " = " + hex(val) + " reload " + hex(tmr_reload[t]) + " pc " + hex(cpu_pc) + " @" + cpu_cyc }\n')
r('proc cpu_enter_irq() {\n','proc cpu_enter_irq() {\n    if tlog { emit "irq pc " + hex(cpu_pc) + " @" + cpu_cyc }\n')
r('alloc tmr_ovf_cyc := 0 ','alloc tlog := false\nproc set_tlog(x) { tlog := x }\nalloc tmr_ovf_cyc := 0 ')
