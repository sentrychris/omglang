#!/bin/sh
[ "$1" = bound ] && { /usr/sbin/ip addr add $ip/${mask:-24} dev $interface; /usr/sbin/ip route add default via $router; echo "lease $ip"; }
exit 0
