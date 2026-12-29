# Runs inside the machine, started by /bin/init (check.toml), as root. What each
# program says goes to /check/said, and how it ended behind it.

say() {
    read -r up rest < /proc/uptime
    echo "test: $1 ($up s)" > /dev/kmsg
}

# go NAME COMMAND...
go() {
    name=$1
    shift
    say "$name"
    mkdir -p "/home/$name"
    env -i PATH=/bin HOME="/home/$name" LC_ALL=C.UTF-8 "$@" > "/check/said/$name" 2>&1 < /dev/null
    echo "it ended with $?" >> "/check/said/$name"
}

mkdir -p /check/said /home
cd /check
echo ';;;omg
alloc x := 41
emit x + 1' > /home/first.omg
go command omg-debug -c x -c next -c x -c go /home/first.omg
talks="/check/cases/blocks.txt /check/cases/calls.txt /check/cases/ends.txt /check/cases/errors.txt /check/cases/others.txt /check/cases/walk.txt"
go cases /check/cases_test /bin/omg-debug /home/cases $talks
go session /check/session_test /bin/omg-debug /home/session
go random /check/random_test /bin/omg-debug /home/random 1 3
go dap /check/dap_test /bin/omg-debug /home/dap 1 5
# With the interpreter.
go vm-cases /check/cases_test --vm /bin/omg-debug /home/vm-cases $talks
go vm-inside /check/inside_test /bin/omg-debug /home/vm-inside
go vm-random /check/random_test --vm /bin/omg-debug /home/vm-random 1 3
cd /check/repo
go lsp /check/lsp_test /bin/omg-lsp /home/lsp --quick
poweroff
