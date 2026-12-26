cd /tmp/w/cg; python3 -I - <<'P'
c=open('/home/user/omglang/tools/gb/gba_core.omg').read()
i=c.index('proc rtc_fill_time'); open('/tmp/w/cg/gba_core.omg','w').write(c[:i]+c[i:].replace('time_ms()','1735689599000',1))
P
/tmp/w/buildn16.sh cg/our /tmp/w/cg/our.omg 2>&1 | tail -3
