export PATH=/usr/bin:/bin:/usr/sbin LC_ALL=C TZ=UTC HOME=/tmp/h USER=root TERM=dumb
mkdir -p /etc /tmp/d /tmp/h/.ssh; cd /tmp/d; printf 'root:x:0:0:root:/root:/usr/bin/bash\n' > /etc/passwd
printf '#!/bin/sh\necho x >> /tmp/d/asked\necho "%s"\n' 'a \$trange password' > right.sh; chmod +x right.sh; cat right.sh; ./right.sh; cat asked
export SSH_ASKPASS=/tmp/d/right.sh SSH_ASKPASS_REQUIRE=force
F=/fbin/omg-folder; /fbin/ask; cat asked; $F shares smb://omgtest@10.0.2.2:4455; cat asked; echo "folders done"; exit
/fbin/ssh-keygen -q -t ed25519 -N '' -f /tmp/h/.ssh/id_ed25519
/fbin/ssh-keygen -q -t ed25519 -N '' -f /tmp/d/host; cp /tmp/h/.ssh/id_ed25519.pub /tmp/d/allowed
printf '%s\n' "Port 2222" "ListenAddress 127.0.0.1" "HostKey /tmp/d/host" "StrictModes no" "PermitRootLogin yes" "AuthorizedKeysFile /tmp/d/allowed" "Subsystem sftp /usr/lib/openssh/sftp-server" > /tmp/d/sshd.conf
/fbin/sshd -f /tmp/d/sshd.conf > sshd.log 2>&1 &
sleep 1
printf 'StrictHostKeyChecking accept-new\nUserKnownHostsFile /tmp/d/known\n' > /tmp/h/.ssh/config
echo go > w; /fbin/between 2222 /tmp/d/w 5000 > b.out 2>&1 &
sleep 1; mkdir ft; cat b.out; timeout 20 $F open sftp://127.0.0.1:$(head -1 b.out)/tmp/d/ft; cat b.out sshd.log
echo "folders done"
