set pagination off
break 'add'
break program.omg:35
break 'Dog.speak'
run
echo --- at the first instruction of the program's work\n
bt
echo --- parts\n
p a
p sum
p *names.list
echo --- shown as in the source\n
source scripts/gdb-omg.py
info args
info locals
p total
p names
p ages
continue
echo --- in walk\n
info locals
info breakpoints
delete 1
delete 2
continue
echo --- in a method\n
bt
next
info locals
finish
p rex
delete
continue
