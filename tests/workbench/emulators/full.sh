# full.sh: every test ROM; what got worse against the base and what is open
cd /home/user/omglang; GB_TEST_OUT=/tmp/w/tn1 CC_FLAGS="-O2" timeout 580 python3 tests/gb/test_roms.py /tmp/roms/gbbundle | tail -1
python3 /tmp/w/cmpfails.py
