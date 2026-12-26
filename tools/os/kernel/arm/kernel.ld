/* The kernel runs at DIRECT_BASE + 1 MiB, as on x86-64. */
ENTRY(_start)
SECTIONS
{
    . = 0x400000100000;
    .text : { *(.head) *(.text .text.*) }
    .rodata : { *(.rodata .rodata.*) }
    . = ALIGN(4096);
    kernel_data = .;
    .data : { *(.data .data.*) }
    . = ALIGN(16);
    __file_end = .;
    __bss_start = ALIGN(4096);
    . = ALIGN(4096);
    .bss : { *(.bss .bss.* COMMON) }
    . = ALIGN(4096);
    _end = .;
    /DISCARD/ : { *(.comment) *(.note*) *(.eh_frame*) *(.ARM.*) }
}
