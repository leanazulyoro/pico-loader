.section ".crt0", "ax"
.arm

.global _start
.type _start, %function
_start:
    // Disable IRQs while we set up. The booted game's IRQ handler is still
    // installed; it's safer to keep them off until the menu UI is settled.
    mrs r0, cpsr
    orr r0, r0, #0x80          // I bit
    msr cpsr_c, r0

    // Set up our own stack at the top of the IGM region.
    ldr sp, =_stack_top

    // Clear .bss
    ldr r0, =__bss_start
    ldr r1, =__bss_end
    mov r2, #0
1:  cmp r0, r1
    strlt r2, [r0], #4
    blt 1b

    // Branch to C entry. The IGM never "returns" in the normal sense; it
    // either loops, restores game state and jumps back, or signals a reboot.
    bl igmMain
2:  b 2b

.pool
.end
