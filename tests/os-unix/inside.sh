# Runs inside the machine, started by /bin/init (check.toml), as root: every
# script in /check/scripts, each in a directory of its own. What they print
# goes to /check/said.

mkdir -p /check/said

# say TEXT: on the serial line, with the seconds since the start
say() {
    read -r up rest < /proc/uptime
    echo "test: $1 ($up s)" > /dev/kmsg
}

# What a script is stuck in, if it does not end: a check that fails once in
# many runs has to be found from the log.
watchman() {
    sleep 100
    say "$1 is still not done"
    ps -ef | while read -r line; do echo "test: $line" > /dev/kmsg; done
    sleep 3
    for p in /proc/[0-9]*; do
        read -r line < "$p/stat"
        echo "test: $line" > /dev/kmsg
    done
    tail -n 5 "/check/said/$1" "/check/said/$1.err" | while read -r line; do echo "test: $line" > /dev/kmsg; done
}

for script in /check/scripts/*.sh; do
    name=$(basename "$script" .sh)
    say "$name"
    watchman "$name" &
    mkdir -p "/home/$name"
    cd "/home/$name"
    env -i PATH=/bin HOME="/home/$name" TZ=UTC LC_ALL=C.UTF-8 /bin/sh "$script" > "/check/said/$name" 2> "/check/said/$name.err" < /dev/null
    kill $!
done
# Somebody types at the shell, with Ctrl-Z and all (tests/shell/typing.omg).
if [ -e /check/typing ]; then
    say typing
    mkdir -p /home/type/bin /home/type/home /home/type/work/beta
    ln -s /bin/sh /home/type/bin/shell
    touch "/home/type/work/a file" /home/type/work/alpha /home/type/work/beta/inner
    PATH="/home/type/bin:$PATH" /check/typing /home/type > /check/said/typing 2>&1
fi
# Somebody puts links in the way of commands (tests/unix/swap.omg).
if [ -e /check/swap ]; then
    say swap
    /check/swap /bin /home/swapped 5000 > /check/said/swap 2>&1
fi
# The editor vi (tests/vi).
if [ -e /check/vi ]; then
    say vi
    mkdir -p /home/vi/files
    ln -s /bin /home/vi/bin
    env -i PATH=/bin HOME=/home/vi LC_ALL=C.UTF-8 /check/vi/commands /bin/ex /home/vi/files < /check/vi/commands.txt > /check/said/vi 2>&1
    env -i PATH=/bin HOME=/home/vi OMG_VI_STATE=/home/vi/state OMG_TEST_PATIENCE=60000 /check/vi/screens /home/vi /bin/sh >> /check/said/vi 2>&1
fi
poweroff
