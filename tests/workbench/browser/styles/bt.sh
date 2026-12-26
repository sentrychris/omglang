# bt.sh SEED N [SHORT...]: random series of settings, ours against Chromium's
cd /tmp/w/sty; /tmp/w/psl/bin/omg --build bt.omg bt > /dev/null || exit 1
python3 bgen.py "$@" || exit 1
(cd /tmp/w/idl; NODE_PATH=$(npm root -g) node tool/con.js /tmp/w/sty/bt.html 300 > /tmp/w/sty/bt.chr) & ./bt bt.in > bt.our; wait
python3 bcmp.py
