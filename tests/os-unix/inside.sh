# Runs inside the machine, started by /bin/init (check.toml), as root: every
# script in /check/scripts, each in a directory of its own. What they print
# goes to /check/said.

mkdir -p /check/said
for script in /check/scripts/*.sh; do
    name=$(basename "$script" .sh)
    echo "test: $name" > /dev/kmsg
    mkdir -p "/home/$name"
    cd "/home/$name"
    env -i PATH=/bin HOME="/home/$name" TZ=UTC LC_ALL=C.UTF-8 /bin/sh "$script" > "/check/said/$name" 2> "/check/said/$name.err" < /dev/null
done
# Somebody types at the shell, with Ctrl-Z and all (tests/shell/typing.omg).
if [ -e /check/typing ]; then
    mkdir -p /home/type/bin /home/type/home /home/type/work/beta
    ln -s /bin/sh /home/type/bin/shell
    touch "/home/type/work/a file" /home/type/work/alpha /home/type/work/beta/inner
    PATH="/home/type/bin:$PATH" /check/typing /home/type > /check/said/typing 2>&1
fi
# Somebody puts links in the way of commands (tests/unix/swap.omg).
if [ -e /check/swap ]; then /check/swap /bin /home/swapped 5000 > /check/said/swap 2>&1; fi
poweroff
