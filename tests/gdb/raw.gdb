set pagination off
break raw.omg:15
run
bt
info args
p *p
up
info locals
p l->ids
p first->next == &l->to
p count
continue
p k
continue
