# firewall shows and changes the rules in /etc/firewall. No other system has it, so what
# it has to say was written by hand. `kernel` plays the part of the system, which says in
# /proc/net/firewall what it goes by.

mkdir -p r/etc r/proc/net r/usr/lib
fw() { firewall --root r "$@" 2>&1; echo "[$?]"; }
kernel() { printf '%b' "$1" > r/proc/net/firewall; }
rules() { cat r/etc/firewall; echo "--"; }

kernel 'state off\n'
fw
kernel 'state on\nfile /etc/firewall\nrule 0 in refuse\n'
fw refuse
rules
kernel 'state on\nfile /etc/firewall\nrule 0\nrule 0\n'
fw allow tcp 22 from network
rules
kernel 'state on\nfile /etc/firewall\nrule 0\nrule 0\nrule 0\n'
fw out refuse any to 10.0.0.0/8
rules

echo "# comments stay" > r/new; echo >> r/new; cat r/etc/firewall >> r/new; cp r/new r/etc/firewall
echo "the same rule again comes first"
fw in allow tcp 22 from network
rules
kernel 'state on\nfile /etc/firewall\nrule 0\n'
fw remove 1 3
rules

echo "mistakes change nothing"
fw allow 80
fw allow tcp 80 from nowhere
fw deny tcp 80
fw remove 2
fw remove
rules
fw check
echo "in allow 80" >> r/etc/firewall
fw check
fw allow udp 53
fw check r/none

echo "what it says"
kernel 'state on\nfile /etc/firewall\nrule 12 in allow ping from network\nrule 1 in refuse\nturned 3 100 in tcp 8000 192.168.7.1\nturned 1 7 out tcp 25 fe80::1\nturned 1 5000 in ping 0 1.2.3.4\nturned 2 8000 out 0 1.2.3.4\n'
fw
kernel 'state on\nfile /etc/firewall\nerror line 4\nrule 0 out refuse to 10.0.0.0/8\n'
fw
kernel 'state closed\nfile /etc/firewall\nerror line 4\n'
fw
kernel 'state on\nfile /etc/firewall\nerror it cannot be read\nrule 0 in refuse\n'
fw

echo "the rules of the system"
rm r/etc/firewall
printf '# from the system\nin allow ping from network\nin refuse\n' > r/usr/lib/firewall
fw check
kernel 'state on\nfile /etc/firewall\nrule 0\nrule 0\nrule 0\n'
fw allow tcp 8080
rules
cat r/usr/lib/firewall
