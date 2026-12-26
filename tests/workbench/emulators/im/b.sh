cd /tmp/w/im
clang --target=armv4t-none-eabi -mcpu=arm7tdmi -marm -c crt.s -o crt.o && clang --target=armv4t-none-eabi -mcpu=arm7tdmi -marm -Os -ffreestanding -fno-builtin -c main.c -o main.o && ld.lld -T ld.x crt.o main.o -o im.elf && llvm-objcopy -O binary im.elf im.gba && ls -la im.gba
