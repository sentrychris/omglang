# try.sh NAME: build the toolchain, its size, and what the compiler takes for a fixed job
cd /home/user/omglang; BASEBIN=${BASE:-/tmp/s12/bin} /tmp/w/mk.sh; python3 /tmp/w/szs.py ${BASE:-/tmp/s12/bin}/omg bin/omg 2>/dev/null | head -${2:-1}; rm -rf /tmp/w/binsave/$1; mkdir -p /tmp/w/binsave/$1; cp -r bin /tmp/w/binsave/$1/; bash /tmp/w/self.sh . $1
