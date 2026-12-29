set pagination off
source scripts/gdb-omg.py
break steps.omg:9 if i.int == 1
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
# A variable that the program never changes.
break steps.omg:7
run
set var limit.int = 100
delete
continue
