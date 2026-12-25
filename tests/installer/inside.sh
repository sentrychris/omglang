# Runs inside the machine of tests/os-install.sh, started by /bin/init (inside.toml), as
# root, beside tests/os-system/inside.sh. It says to the kernel's log, which is on COM1,
# how far the window is. /tmp/said-installer has what it shows, as a screen reader would
# read it.

say() { echo "test: $*" > /dev/kmsg; }
until_said() { until grep -q -e "$1" /tmp/said-installer 2> /dev/null; do sleep 0.2; done; }

until_said 'textbox "Your password" \[focused\]'
say "installer: the password"
until_said 'sdb, 734 MB'
say "installer: the disks"
until_said 'textbox "Name of the computer".*\[focused\]'
say "installer: the computer"
until_said 'checkbox "Encrypt the files".*\[focused\]'
say "installer: encryption"
until_said 'type: erase sdb'
say "installer: the last question"
# How long this takes is up to the disk, so it is told how far it is.
far=; same=0
until grep -q '"OMG OS is installed"' /tmp/said-installer; do
    now=$(sed -n 's/.*progressbar "Installing" = //p' /tmp/said-installer)
    same=$((same + 1))
    [ "$now" = "$far" ] || { say "installer: $now"; same=0; }
    far=$now
    # A minute without a step: what does the window show?
    [ $same != 120 ] || while IFS= read -r line; do echo "look: $line" > /dev/kmsg; done < /tmp/said-installer
    sleep 0.5
done
say "installer: installed"
