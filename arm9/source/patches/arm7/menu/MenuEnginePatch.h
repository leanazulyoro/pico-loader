#pragma once
#include "patches/Patch.h"

/// @brief Arm7 patch for the in-game menu. Hooks the same OSi_IrqVBlank slot the
///        cheat engine uses, so it cannot be installed together with
///        \see CheatEnginePatch (the patch registration site must gate on this).
///
/// The patch runs every VBlank, polls REG_KEYINPUT for the four configured
/// hotkey combos (exit, reboot, brightness, clock), and writes an action code
/// to a shared word that the arm9-side menu patch reads and dispatches.
class MenuEnginePatch : public Patch
{
public:
    /// @brief Constructs a MenuEnginePatch.
    /// @param exitHotkey         REG_KEYINPUT-style active-high bitmask that returns to the launcher.
    /// @param rebootHotkey       Bitmask that reboots the current ROM via launcher round-trip.
    /// @param brightnessHotkey   Bitmask that cycles screen brightness.
    /// @param clockHotkey        Bitmask that briefly displays the current time.
    /// @param defaultBrightness  Initial brightness level (0..3) applied at ROM boot.
    /// @param flags              See PicoLoaderMenuFlags in picoLoader7.h.
    MenuEnginePatch(u16 exitHotkey, u16 rebootHotkey, u16 brightnessHotkey,
                    u16 clockHotkey, u8 defaultBrightness, u8 flags)
        : _exitHotkey(exitHotkey), _rebootHotkey(rebootHotkey)
        , _brightnessHotkey(brightnessHotkey), _clockHotkey(clockHotkey)
        , _defaultBrightness(defaultBrightness), _flags(flags) { }

    bool FindPatchTarget(PatchContext& patchContext) override;
    void ApplyPatch(PatchContext& patchContext) override;

    /// @brief Returns the target address of the menu action word in the patch heap,
    ///        for the arm9-side patch to poll. Only valid after ApplyPatch has run.
    const void* GetPendingActionAddress() const { return _pendingActionAddress; }

private:
    u16 _exitHotkey;
    u16 _rebootHotkey;
    u16 _brightnessHotkey;
    u16 _clockHotkey;
    u8 _defaultBrightness;
    u8 _flags;
    u32* _vblankIrqHandler = nullptr;
    const u32* _foundPattern = nullptr;
    bool _thumb = false;
    const void* _pendingActionAddress = nullptr;
};
