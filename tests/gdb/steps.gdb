set pagination off
source scripts/gdb-omg.py
break steps.omg:8 if i.int == 1
run
info locals
p (long)rt_try_top
next
next
next
next
next
next
info locals
delete
continue
