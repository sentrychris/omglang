# A Bochs that remembers page addresses

Neither QEMU (without KVM) nor Bochs keeps entries of the TLB when CR3 is written with bit 63
(PCID), so a kernel that forgets to forget looks right in both. With `bochs-pcid.patch` on
Bochs 2.7 (Ubuntu's `bochs_2.7+dfsg.orig.tar.xz`) every PCID keeps its entries as long as the
processor's manual allows. With `BX_FORGET=1` in the environment it does not.

    ./configure --enable-smp --enable-cpu-level=6 --enable-x86-64 --enable-long-phy-address \
        --enable-pci --enable-repeat-speedups --enable-fast-function-calls --enable-debugger \
        --enable-readline=no --enable-debugger-gui=no --enable-avx --enable-evex --enable-vmx=2 \
        --enable-svm --enable-x86-debugger --with-x11 --disable-docbook && make -j4

(needs libx11-dev and libxrandr-dev; without `--enable-debugger` two cores do not work well.)
`BX=.../bochs bash run4.sh IMAGE SECONDS "last line" broadwell_ult 2` runs an image whose tests
are /bin/init, on an X display :77. Used for `tools/os/kernel/apart.omg` on 2026-12-26.
