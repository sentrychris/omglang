# dbg.py on|off: a line on the serial port whenever BBR changes its state, or a round trip is over
import sys
p='/tmp/os/tcpc/tools/os/kernel/tcp_bbr.omg'; s=open(p).read()
M='# DEBUG-BEGIN\n'
if M in s: s=s[:s.index(M)]; s=s.replace("    bbr_trace(sk, at)\n","")
if sys.argv[1]=='on':
    s=s.replace("""    bbr_set_rate(sk, at, b.gain)
    return bbr_set_cwnd(sk, at)
}
""","""    bbr_set_rate(sk, at, b.gain)
    bbr_trace(sk, at)
    return bbr_set_cwnd(sk, at)
}
""")
    s+=M+"""
alloc bbr_said := 0
proc bbr_trace(sk, at) {
    alloc b := Bbr(at)
    if ta_taken == 0 or (b.round_new == 0 and bbr_said == b.state) { return 0 }
    if tk(sk, SK_RPORT) != 9000 { return 0 }
    bbr_said := b.state
    ser_puts(\"[BBR]\")
"""+"".join('    ser_puts(" %s ") ser_dec(%s)\n'%(n,e) for n,e in [("t","ta_now // 1000"),("st","b.state"),("bw","b.bw // 1000"),("now","b.bw_now // 1000"),("old","b.bw_before // 1000"),("sh","min2(b.bw_short // 1000, 99999)"),("rate","ta_rate // 1000"),("lim","ta_limited"),("rtt","b.rtt"),("ack","ta_rtt"),("cwnd","tk(sk, TK_CWND) // 1000"),("pipe","tcp_pipe(sk) // 1000"),("long","min2(b.flight_long // 1000, 99999)"),("short","min2(b.flight_short // 1000, 99999)"),("full","b.full"),("lost","tk(sk, TK_LOST) // 1000"),("del","tk(sk, TK_DELIVERED) // 1000"),("mode","tk(sk, TK_MODE)"),("ex","b.extra // 1000"),("wnd","tk(sk, TK_SND_WND) // 1000")])+"""    ser_puts("\\n")
    return 0
}
"""
open(p,'w').write(s)
