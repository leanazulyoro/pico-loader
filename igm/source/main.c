// In-game menu (IGM) ARM9 entry point.
//
// SKELETON for the build pipeline. Real menu UI / state save & restore /
// hotkey actions are intentionally not yet implemented; this binary just
// spin-loops so that the build, linker layout, and arm7 load-and-jump
// integration can be validated independently of the menu logic.
//
// See plan Phase 3.3 (issue #4) for what this needs to grow into.

typedef unsigned int  u32;
typedef unsigned char u8;

// Marker word the arm7 patch / a debugger can read to confirm the IGM was
// actually entered. Lives in the IGM's .bss so it ends up inside the loaded
// binary, not in shared memory.
volatile u32 gIgmAliveMarker;

#define IGM_ALIVE_MAGIC  0x49474D21u   // "IGM!"

void igmMain(void)
{
    gIgmAliveMarker = IGM_ALIVE_MAGIC;

    // Hang here. Real menu loop replaces this in a follow-up PR.
    for (;;)
    {
        // Empty body. Could __asm__("mcr p15, 0, r0, c7, c0, 4") to enter
        // wait-for-interrupt and save power, but IRQs are disabled at entry
        // so that wouldn't wake up cleanly anyway.
    }
}
