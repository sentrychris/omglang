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
# There are two systems on the card. SELECT held down at the start takes the
# other one than omgos/choose.txt says. The buttons pull their pins down, and
# button A has to be up: pins without power would look like all of them pressed.
setenv own 0
if fatload mmc 0:1 ${scriptaddr} omgos/choose.txt; then
  env import -t -r ${scriptaddr} ${filesize} own
fi
if gpio input PA0; then
  echo Button A is down, or the buttons cannot be read
else
  if gpio input PA5; then
    if test "${own}" = "1"; then setenv own 0; else setenv own 1; fi
  fi
fi
# OMG OS's own kernel is on trial. How far it got is in a register that keeps its value
# over a restart: tools/os/kernel/arm/last.omg says what the numbers mean. If it stopped,
# the other system comes this time and writes what it said to the card. 5: it ran.
# Then somebody may just have switched off with the button held down, and what it said
# is gone from memory.
setenv stage 0
setexpr.l note *0x07000118 \& 0xffffff00
if itest.l 0x${note} == 0x4f574e00; then
  setexpr.l stage *0x07000118 \& 0xff
  mw.l 0x07000118 0
  if test "${stage}" = "5"; then
    if itest.l *0x62060000 != 0x43474244; then setenv stage 0; fi
  fi
fi
if test "${stage}" != "0"; then
  echo The own kernel stopped the last time at stage ${stage}
  setenv own 0
fi
if test "${own}" = "1"; then
  # The start-up code of the processor lies at the beginning of memory, where
  # this kernel would move itself to: hence other places than usual.
  setenv kernel_addr_r 0x40300000
  setenv ramdisk_addr_r 0x48000000
  setenv bootargs console=serial screen=${screen} omg.screen=${screen} omg.sure=${screen_sure} omg.memory=${memory}
  if fatload mmc 0:1 ${kernel_addr_r} omgos/own/kernel; then
    if fatload mmc 0:1 ${fdt_addr_r} omgos/screen-${screen}.dtb; then
      if fatload mmc 0:1 ${ramdisk_addr_r} omgos/own/system; then
        mw.l 0x62060000 0x43474244
        mw.l 0x62060004 0 2
        mw.l 0x07000118 0x4f574e01
        # The watchdog: the whole chip, 16 seconds, and it begins now.
        mw.l 0x030090b4 1
        mw.l 0x030090b0 0x14af
        mw.l 0x030090b8 0xb1
        booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
        mw.l 0x030090b8 0
        mw.l 0x07000118 0
      fi
    fi
  fi
fi
setenv bootargs console=ttyS0,115200 console=tty0 vt.global_cursor_default=0 panic=20 omg.screen=${screen} omg.sure=${screen_sure} omg.memory=${memory} omg.own=${stage}
if fatload mmc 0:1 ${kernel_addr_r} omgos/kernel; then
  if fatload mmc 0:1 ${fdt_addr_r} omgos/screen-${screen}.dtb; then
    if fatload mmc 0:1 ${ramdisk_addr_r} omgos/system; then
      booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
    fi
  fi
fi
echo A FILE IS MISSING IN omgos
while true; do gpio toggle PI11; sleep 1; done
