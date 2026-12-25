#!/bin/bash
# Prints the script `memory`: windows, messages and looks at the calendar
# that come and go again and again. DIR/memory has the kilobytes that the
# shell uses, first after some of each and then after 40 more of one kind.
#
# What is made for each of them is taken away with it. If something in it
# holds itself, by a proc that is stored in what it calls, it stays: 4 KB
# for the button of a window in the bar, 320 for a message.

rounds() {
    local i
    for ((i = 0; i < $2; i++)); do
        case $1 in
        window)
            echo 'run BIN/other Come 200 150 66AA88 DIR/come'
            echo 'wait Come'
            echo 'until file DIR/said button "Come"'
            echo 'until front Come'
            echo 'key alt+f4'
            echo 'gone Come'
            echo 'until nofile DIR/said button "Come"' ;;
        message)
            echo 'run BIN/do.sh DIR backup'
            echo 'until file DIR/said Backup'
            echo 'click 993 690'
            echo 'until nofile DIR/said Backup' ;;
        calendar)
            echo 'click 990 746'
            echo 'until file DIR/said Calendar'
            echo 'key escape'
            echo 'until nofile DIR/said Calendar' ;;
        esac
    done
}

look() {
    echo 'sleep 200'
    echo "run BIN/do.sh DIR memory $1"
    echo "until file DIR/memory $1"
}

echo 'wait Bar'
echo 'until file DIR/said Echo'
rounds window 10
rounds message 10
rounds calendar 10
look start
for what in window message calendar; do
    rounds $what 40
    look $what
done
echo quit
