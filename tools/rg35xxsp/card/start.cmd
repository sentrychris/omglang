# What U-Boot does on the first card. It becomes omgos/start.scr:
#   mkimage -A arm64 -T script -C none -d start.cmd start.scr
echo OMG OS for the RG35XXSP
# Two lights: PI11 alone says that U-Boot runs, both that the kernel is being
# read, PI12 (green) alone that the kernel has begun.
gpio set PI12
# Of the two kinds of memory in these handhelds LPDDR3 needs 1.2 V. The loader
# sets that, but then U-Boot sets what its device tree says, which is 1.1 V, for
# LPDDR4: single bits flip, and everything stops sooner or later. The loader's
# note in a register of the clock says which kind it is: it is written only after the
# memory was trained as that kind and kept what was written to it. Both voltages are
# those of ROCKNIX for this handheld (CONFIG_AXP_DCDC3_VOLT=1200 in its
# anbernic_rg35xx_h700_lpddr3_defconfig, 1100 in the one for lpddr4). 0x46 is 1.2 V in
# DCDC3's register: 0.5 V and 10 mV for each step (axp717_dcdc3_ranges in Linux).
setenv memory lpddr4
if itest.l *0x07000114 == 0x4f4d4723; then
  setenv memory lpddr3
  i2c dev 0
  i2c mw 0x34 0x85 0x46 1
fi
echo Memory: ${memory}
setenv screen a
setenv screen_sure 0
# Written by the program itself: which of the two kinds of screen, and
# whether somebody has said that it can be read.
if fatload mmc 0:1 ${scriptaddr} omgos/screen.txt; then
  env import -t ${scriptaddr} ${filesize} screen screen_sure
fi
setenv bootargs console=ttyS0,115200 console=tty0 vt.global_cursor_default=0 panic=20 omg.screen=${screen} omg.sure=${screen_sure} omg.memory=${memory}
if fatload mmc 0:1 ${kernel_addr_r} omgos/kernel; then
  if fatload mmc 0:1 ${fdt_addr_r} omgos/screen-${screen}.dtb; then
    if fatload mmc 0:1 ${ramdisk_addr_r} omgos/system; then
      booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
    fi
  fi
fi
echo A FILE IS MISSING IN omgos
while true; do gpio toggle PI11; sleep 1; done
