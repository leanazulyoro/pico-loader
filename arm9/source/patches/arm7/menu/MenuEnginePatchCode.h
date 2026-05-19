#pragma once
#include "sections.h"
#include "patches/PatchCode.h"

DEFINE_SECTION_SYMBOLS(patch_menuengine);

extern "C" void menuengine_entry_arm(void);
extern "C" void menuengine_entry(void);

extern u16 menuengine_exitHotkey;
extern u16 menuengine_rebootHotkey;
extern u16 menuengine_brightnessHotkey;
extern u16 menuengine_clockHotkey;
extern u8 menuengine_currentBrightness;
extern u8 menuengine_defaultBrightness;
extern u8 menuengine_flags;
extern u32 menuengine_pendingAction;

class MenuEnginePatchCode : public PatchCode
{
public:
    MenuEnginePatchCode(PatchHeap& patchHeap,
                        u16 exitHotkey, u16 rebootHotkey,
                        u16 brightnessHotkey, u16 clockHotkey,
                        u8 defaultBrightness, u8 flags)
        : PatchCode(SECTION_START(patch_menuengine), SECTION_SIZE(patch_menuengine), patchHeap)
    {
        menuengine_exitHotkey = exitHotkey;
        menuengine_rebootHotkey = rebootHotkey;
        menuengine_brightnessHotkey = brightnessHotkey;
        menuengine_clockHotkey = clockHotkey;
        menuengine_defaultBrightness = defaultBrightness;
        menuengine_currentBrightness = defaultBrightness;
        menuengine_flags = flags;
        menuengine_pendingAction = 0;
    }

    const void* GetMenuEngineFunction() const
    {
        return GetAddressAtTarget((void*)menuengine_entry);
    }

    const void* GetMenuEngineFunctionArm() const
    {
        return GetAddressAtTarget((void*)menuengine_entry_arm);
    }

    const void* GetPendingActionAddress() const
    {
        return GetAddressAtTarget((void*)&menuengine_pendingAction);
    }
};
