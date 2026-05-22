.cpu arm7tdmi
.section "patch_menuengine", "ax"
.syntax unified

// In-game menu engine. Runs every VBlank from the patched OSi_IrqVBlank slot.
// Reads REG_KEYINPUT, debounces four configurable hotkey combos, and writes an
// action code (1=exit, 2=reboot, 3=brightness, 4=clock) to menuengine_pendingAction.
// The arm9-side menu patch polls that word and performs the actual action.
// Calling convention mirrors CheatEnginePatchCode so the install pattern is identical.

.equ REG_KEYINPUT,       0x04000130
.equ KEY_MASK_10,        0x3FF
.equ HOLD_THRESHOLD,     30                  // ~0.5s at 60 Hz

.equ DATA_OFF_HOLD,      8                   // u32 holdCounter[4]
.equ DATA_OFF_FIRED,     24                  // u8 firedMask
.equ DATA_OFF_PENDING,   28                  // u32 pendingAction

// HOMEBREW_BOOTSTUB at 0x02FF4000. Set up by pico-loader for homebrew ROMs
// when the launcher provides a launcherPath (which we always do via v4 boot).
// Layout: u64 bootSig (offset 0) + void* arm9Reboot (8) + void* arm7Reboot (12)
.equ HOMEBREW_BOOTSTUB_ADDR,    0x02FF4000
.equ HOMEBREW_BOOTSTUB_SIG_LO,  0x746F6F62  // "boot" LE
.equ HOMEBREW_BOOTSTUB_SIG_HI,  0x62757473  // "stub" LE
.equ HOMEBREW_BOOTSTUB_OFF_ARM7_REBOOT, 12

.arm
.global menuengine_entry_arm
.type menuengine_entry_arm, %function
menuengine_entry_arm:
    adr r12, menuengine_entry + 1
    bx r12

.thumb
.global menuengine_entry
.type menuengine_entry, %function
menuengine_entry:
    pop {r0, r1}
    mov lr, r1
    push {r4, r5, r6, r7, lr}

    // r4 = pressed mask (REG_KEYINPUT is active-low; invert so 1 = pressed)
    ldr r0, =REG_KEYINPUT
    ldrh r0, [r0]
    ldr r1, =KEY_MASK_10
    ands r0, r1
    eors r0, r1
    movs r4, r0

    // r5 = pointer to data block (PC-relative ADR; data must be forward & 4-aligned)
    adr r5, menuengine_data

    // Loop over four hotkey slots: i in r6 = 0..3
    movs r6, #0
.Lhotkey_loop:
    // hotkey config at offset (i << 1)
    lsls r7, r6, #1
    ldrh r0, [r5, r7]
    cmp r0, #0
    beq .Lhotkey_skip

    // pressed AND mask == mask  =>  all bits held
    movs r1, r4
    ands r1, r0
    cmp r1, r0
    bne .Lhotkey_release

    // held: increment holdCounter[i] (offset 8 + i*4)
    lsls r7, r6, #2
    adds r7, #DATA_OFF_HOLD
    ldr r1, [r5, r7]
    adds r1, #1
    str r1, [r5, r7]
    cmp r1, #HOLD_THRESHOLD
    blo .Lhotkey_skip

    // build bit = 1 << i; check firedMask before firing
    ldrb r2, [r5, #DATA_OFF_FIRED]
    movs r3, #1
    lsls r3, r6
    movs r1, r3
    ands r3, r2
    bne .Lhotkey_skip                       // already fired this hold

    // fire: firedMask |= bit; pendingAction = i + 1
    orrs r2, r1
    strb r2, [r5, #DATA_OFF_FIRED]
    movs r2, r6
    adds r2, #1
    str r2, [r5, #DATA_OFF_PENDING]

    // Exit hotkey (i == 0) ALSO triggers soft-reset to launcher via the
    // homebrew bootstub. Only fires when bootSig is valid, which means
    // pico-loader has set up the bootstub for this ROM (currently homebrew
    // only; retail games will silently skip here).
    cmp r6, #0
    bne .Lhotkey_skip

    ldr r0, =HOMEBREW_BOOTSTUB_ADDR
    ldr r1, [r0]
    ldr r2, =HOMEBREW_BOOTSTUB_SIG_LO
    cmp r1, r2
    bne .Lhotkey_skip
    ldr r1, [r0, #4]
    ldr r2, =HOMEBREW_BOOTSTUB_SIG_HI
    cmp r1, r2
    bne .Lhotkey_skip

    // bootSig matches: jump to arm7Reboot. Does not return.
    ldr r1, [r0, #HOMEBREW_BOOTSTUB_OFF_ARM7_REBOOT]
    bx r1

.Lhotkey_release:
    // reset holdCounter[i]
    lsls r7, r6, #2
    adds r7, #DATA_OFF_HOLD
    movs r1, #0
    str r1, [r5, r7]
    // clear firedMask bit i
    ldrb r2, [r5, #DATA_OFF_FIRED]
    movs r3, #1
    lsls r3, r6
    bics r2, r3
    strb r2, [r5, #DATA_OFF_FIRED]

.Lhotkey_skip:
    adds r6, #1
    cmp r6, #4
    blo .Lhotkey_loop

    pop {r4, r5, r6, r7}
    pop {r3}
    bx r3

.balign 4

// Data block. Layout MUST stay in sync with offsets in MenuEnginePatchCode.h
// and the DATA_OFF_* equates above. Total size = 32 bytes.
menuengine_data:

.global menuengine_exitHotkey
menuengine_exitHotkey:          .hword 0    // +0

.global menuengine_rebootHotkey
menuengine_rebootHotkey:        .hword 0    // +2

.global menuengine_brightnessHotkey
menuengine_brightnessHotkey:    .hword 0    // +4

.global menuengine_clockHotkey
menuengine_clockHotkey:         .hword 0    // +6

menuengine_holdCounters:        .word 0     // +8  exit
                                .word 0     // +12 reboot
                                .word 0     // +16 brightness
                                .word 0     // +20 clock

menuengine_firedMask:           .byte 0     // +24

.global menuengine_currentBrightness
menuengine_currentBrightness:   .byte 0     // +25

.global menuengine_defaultBrightness
menuengine_defaultBrightness:   .byte 0     // +26

.global menuengine_flags
menuengine_flags:               .byte 0     // +27

.global menuengine_pendingAction
menuengine_pendingAction:       .word 0     // +28

.pool
.end
