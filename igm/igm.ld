/*
 * Linker script for the in-game menu (IGM) ARM9 binary.
 *
 * Output: a raw binary copied to /_pico/igm9.bin on the SD card. The arm7
 * hotkey patch (see arm9/source/patches/arm7/menu/) loads the file into main
 * RAM at LOAD_ADDR and jumps the ARM9 to it.
 *
 * NOTE: 0x02F88000 is in DSi-extended main RAM. DS / DS Lite (which only have
 * 4MB at 0x02000000-0x023FFFFF) will need a different load address strategy
 * (likely dynamic, computed from the booted ROM's arena layout). Tracked
 * separately; the build skeleton ships with the DSi address as a placeholder.
 */

OUTPUT_FORMAT("elf32-littlearm", "elf32-bigarm", "elf32-littlearm")
OUTPUT_ARCH(arm)
ENTRY(_start)

LOAD_ADDR    = 0x02F88000;
IGM_SIZE     = 64K;

MEMORY
{
    ram (rwx) : ORIGIN = LOAD_ADDR, LENGTH = IGM_SIZE
}

SECTIONS
{
    .text LOAD_ADDR :
    {
        __text_start = .;
        KEEP (*(.crt0))
        *(.text*)
        *(.rodata*)
        . = ALIGN(4);
        __text_end = .;
    } > ram

    .data :
    {
        __data_start = .;
        *(.data*)
        . = ALIGN(4);
        __data_end = .;
    } > ram

    .bss (NOLOAD) :
    {
        __bss_start = .;
        *(.bss*)
        *(COMMON)
        . = ALIGN(4);
        __bss_end = .;
    } > ram

    _stack_top = LOAD_ADDR + IGM_SIZE;

    /DISCARD/ :
    {
        *(.note.*)
        *(.comment)
        *(.ARM.attributes)
        *(.ARM.exidx*)
        *(.ARM.extab*)
    }
}
