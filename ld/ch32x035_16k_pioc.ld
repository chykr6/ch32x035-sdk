/* SPDX-License-Identifier: MIT
 * CH32X035 memory map. Symbols match the WCH handle_reset copy loop.
 */
ENTRY(_start)
__stack_size = 2048;
PROVIDE(_stack_size = __stack_size);

MEMORY
{
    FLASH (rx)  : ORIGIN = 0x00000000, LENGTH = 62K
    RAM   (rwx) : ORIGIN = 0x20000000, LENGTH = 16K
    PIOC  (rw)  : ORIGIN = 0x20004000, LENGTH = 4K
}

SECTIONS
{
    .init :
    {
        _sinit = .;
        KEEP(*(.init))
        . = ALIGN(4);
        _einit = .;
    } > FLASH

    .vector :
    {
        KEEP(*(.vector))
        . = ALIGN(64);
    } > FLASH

    .text :
    {
        *(.text .text.* .gnu.linkonce.t.*)
        *(.rodata .rodata.* .gnu.linkonce.r.*)
        KEEP(*(.fini))
        . = ALIGN(4);
        PROVIDE(_etext = .);
        PROVIDE(_eitcm = .);
    } > FLASH

    .preinit_array :
    {
        PROVIDE_HIDDEN(__preinit_array_start = .);
        KEEP(*(.preinit_array))
        PROVIDE_HIDDEN(__preinit_array_end = .);
    } > FLASH
    .init_array :
    {
        PROVIDE_HIDDEN(__init_array_start = .);
        KEEP(*(SORT_BY_INIT_PRIORITY(.init_array.*)))
        KEEP(*(.init_array .ctors .ctors.*))
        PROVIDE_HIDDEN(__init_array_end = .);
    } > FLASH
    .fini_array :
    {
        PROVIDE_HIDDEN(__fini_array_start = .);
        KEEP(*(SORT_BY_INIT_PRIORITY(.fini_array.*)))
        KEEP(*(.fini_array .dtors .dtors.*))
        PROVIDE_HIDDEN(__fini_array_end = .);
    } > FLASH

    /* One contiguous word-aligned flash image for code and initialized data. */
    .data : ALIGN(4)
    {
        _data_vma = .;
        *(.ramfunc .ramfunc.*)
        *(.data .data.* .gnu.linkonce.d.*)
        . = ALIGN(8);
        PROVIDE(__global_pointer$ = . + 0x800);
        *(.sdata .sdata.* .sdata2 .sdata2.* .gnu.linkonce.s.*)
        *(.srodata .srodata.*)
        . = ALIGN(4);
        _edata = .;
    } > RAM AT> FLASH
    _data_lma = LOADADDR(.data);

    .bss (NOLOAD) :
    {
        . = ALIGN(4);
        _sbss = .;
        *(.sbss .sbss.* .gnu.linkonce.sb.*)
        *(.bss .bss.* .gnu.linkonce.b.*)
        *(COMMON)
        . = ALIGN(4);
        _ebss = .;
    } > RAM
    PROVIDE(_end = _ebss);
    PROVIDE(end = _ebss);

    .stack ORIGIN(RAM) + LENGTH(RAM) - __stack_size (NOLOAD) :
    {
        _heap_end = .;
        _susrstack = .;
        . += __stack_size;
        _eusrstack = .;
    } > RAM

    .pixel_pioc ORIGIN(PIOC) (NOLOAD) :
    {
        __pixel_pioc_start = .;
        KEEP(*(.pixel_pioc .pixel_pioc.* .pioc .pioc.*))
        __pixel_pioc_end = .;
    } > PIOC

    ASSERT(_ebss <= _susrstack, "RAM overlaps stack")
    ASSERT(_data_lma + SIZEOF(.data) <= ORIGIN(FLASH) + LENGTH(FLASH), "Image exceeds 62 KiB Flash")
    ASSERT(__pixel_pioc_start == 0x20004000, "PIOC SRAM base mismatch")
    ASSERT(SIZEOF(.pixel_pioc) <= LENGTH(PIOC), "PIOC exceeds 4 KiB")
}
