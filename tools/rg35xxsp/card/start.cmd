# What U-Boot does on the first card. It becomes omgos/start.scr:
#   mkimage -A arm64 -T script -C none -d start.cmd start.scr
echo OMG OS for the RG35XXSP
# Two lights: PI11 alone says that U-Boot runs, both that the kernel is being
# read, PI12 (green) alone that the kernel has begun.
gpio set PI12
setenv screen a
setenv screen_sure 0
# Written by the program itself: which of the two kinds of screen, and
# whether somebody has said that it can be read.
if fatload mmc 0:1 ${scriptaddr} omgos/screen.txt; then
  env import -t ${scriptaddr} ${filesize} screen screen_sure
fi
setenv bootargs console=ttyS0,115200 console=tty0 vt.global_cursor_default=0 panic=20 omg.screen=${screen} omg.sure=${screen_sure}
if fatload mmc 0:1 ${kernel_addr_r} omgos/kernel; then
  if fatload mmc 0:1 ${fdt_addr_r} omgos/screen-${screen}.dtb; then
    if fatload mmc 0:1 ${ramdisk_addr_r} omgos/system; then
      booti ${kernel_addr_r} ${ramdisk_addr_r}:${filesize} ${fdt_addr_r}
    fi
  fi
fi
echo A FILE IS MISSING IN omgos
while true; do gpio toggle PI11; sleep 1; done
