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
until_said '"OMG OS is installed"'
say "installer: installed"
