# in.sh PART: runs on OMG OS
export PATH=/usr/bin:/bin:/usr/sbin LC_ALL=C TZ=UTC HOME=/root TERM=dumb
export CUT_MS=6000
mkdir -p /tmp /root /etc /var/tmp; cd /tmp
[ -e /etc/passwd ] || printf 'root:x:0:0:root:/root:/usr/bin/bash\n' > /etc/passwd
bash /mounted$1.sh /fbin /tmp/d 2>&1 | while IFS= read -r l; do echo "folder $l"; done
echo "folders done"
