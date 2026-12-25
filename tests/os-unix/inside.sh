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
poweroff
