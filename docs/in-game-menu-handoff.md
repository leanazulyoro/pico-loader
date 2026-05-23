# In-game Menu — Session Handoff (2026-05-22)

Picking up tomorrow? Read this first. Cross-repo state for the in-game menu feature; the active blocker lives in this repo.

## Where everything is

| Repo / branch | What's there |
|---|---|
| `leanazulyoro/pico-launcher` `develop` | Phase 2 fully merged — settings, JSON serializer, v4 header write, auto-relaunch path, docs |
| `leanazulyoro/pico-loader` `develop` | API v4 header, shared-mem contract, ARM7 menu engine patch class, IGM binary build skeleton |
| `leanazulyoro/pico-loader` `feature/exit-hotkey` | Open PR #12: v4 IPC plumbing + `MenuEnginePatch` registration **disabled** (it crashes retail boot) |
| Local plan (Claude memory) | `/Users/leandroalmeida/.claude/plans/i-want-an-in-game-resilient-pond.md` — full architectural plan, TWiLight-style modal IGM |

## What works today on hardware (DSpico on DS Lite)

- Pico Launcher boots, ROMs launch (when ROMs are at top-level dirs, see "Known launcher bug" below).
- New `inGameMenu*` settings auto-populate in `/_pico/settings.json` with defaults on first save.
- Hand-edited settings round-trip correctly through the launcher.
- The loader's v4 IPC plumbing arm7→arm9 is in place; no observable regression vs. the pre-v4 Phase 2 build.
- `igm9.bin` builds and ships at `/_pico/igm9.bin` (currently spin-loops; not yet loaded at runtime).

## What's blocked — the exit hotkey

PR [leanazulyoro/pico-loader#12](https://github.com/leanazulyoro/pico-loader/pull/12).

**Goal**: hold a button combo (default L+R+Start) during a running ROM → soft-reset back to Pico Launcher.

**Approach taken**: arm7 hotkey-detection patch (`MenuEnginePatch`) installs into the running ROM's `OSi_IrqVBlank` (same install pattern as `CheatEnginePatch`). When the exit hotkey fires, it checks `HOMEBREW_BOOTSTUB->bootSig` at `0x02FF4000` and, if valid, jumps to `arm7Reboot`.

**Why it doesn't work**:

1. **On homebrew** (e.g. GBARunner3): `OSi_IrqVBlank` is a Nintendo SDK function. libnds-based homebrew doesn't have it, so the patch's pattern-find fails and the patch never installs. Hotkey never fires.
2. **On retail games**: the pattern matches and the patch installs — **but installation breaks game boot** (blank screen). Tested with `inGameMenuEnabled: false` in settings to skip registration → retail games launch fine, confirming `MenuEnginePatch` itself is the culprit.
3. **Retail-bootstub workaround was attempted** (extending `HandleHomebrewPatching` to retail games when v4 menu enabled). It crashed retail games independently — bootstub patch space at NTR-adjusted address `0x02304000` collides with retail games' arm9 region on DS Lite. Reverted in commit `40f3b7d`.

**Current state of PR #12**: keeps the v4 IPC plumbing, `MenuEnginePatch` class, asm code in tree but **gated off** via `(void)menuConfig;` in `Arm7Patcher.cpp`. Re-enable by restoring the original `AddPatch(new MenuEnginePatch(...))` call there.

**What we don't know**: WHY `MenuEnginePatch` install crashes retail boot. The install code in `MenuEnginePatch.cpp` is byte-for-byte identical to `CheatEnginePatch.cpp` (different function pointers, same instruction overwriting). The asm body (`MenuEnginePatchCode.s`) looks syntactically and semantically correct from inspection. Need on-hardware tracing to narrow further.

## Suggested next steps (in priority order)

1. **Set up a DS emulator with debugger** (no$gba or melonDS) so we can step through the patched VBlank handler and see where retail games crash. Without that we'll keep banging on dead ends.
2. **Or** find a printf-to-SD path so the patch can log diagnostic info at runtime on real hardware.
3. **Then** debug `MenuEnginePatch` install. Likely angles to investigate first:
   - Stack discipline at the patched entry point (compare carefully with `CheatEnginePatchCode.s`'s 3-register push vs our 5-register push — net `sp` delta is the same but maybe the game's IRQ handler expects something specific)
   - Section layout (literal pool placement, data block offsets)
   - The `c5counter` increment in cheat engine that we omitted — could it matter?
4. **Once exit hotkey works**, the rest of Phase 4/5 follows the same patch + arm9-dispatch pattern.

## Known pre-existing pico-launcher bug (separate from our work)

`f_chdir`/`f_getcwd` interaction in pico-launcher's `RomBrowserController` fails when ROMs are nested 2+ levels deep. The launcher builds `romPath` as just `/<filename>` instead of `/parent/dir/<filename>`, and the loader can't open it → "Failed to open the rom file".

**Workaround applied to this user's SD card**: ROMs are now at top-level dirs (`/nds/`, `/gba/`), not `/ROMs/nds/`, `/ROMs/gba/`.

Worth filing upstream against `LNH-team/pico-launcher` eventually. The fix likely involves either checking `f_chdir`'s return value (currently ignored at `RomBrowserController.cpp:235`) or replacing the `f_getcwd`-based path construction with a path built from `_triggerFileInfo`'s `FastFileRef` directory metadata.

## Environment cheat sheet

```sh
# BlocksDS Docker image (already pulled by user)
docker pull skylyrac/blocksds:slim-latest

# Shell helper (in user's ~/.zshrc)
blocksds() {
    docker run --rm -it -v "$PWD:/work" -w /work skylyrac/blocksds:slim-latest "$@"
}

# Build the loader
cd /Users/leandroalmeida/www/pico-loader
blocksds make loader9 loader7 igm     # skip 'make' which fails on dotnet step

# Build the launcher
cd /Users/leandroalmeida/www/pico-launcher
blocksds make

# SD card mount point
/Volumes/DSPICO

# Deploy targets (rename picoLoader9_DSPICO.bin → picoLoader9.bin on copy)
cp pico-launcher/LAUNCHER.nds          /Volumes/DSPICO/_picoboot.nds
cp pico-loader/picoLoader7.bin         /Volumes/DSPICO/_pico/picoLoader7.bin
cp pico-loader/picoLoader9_DSPICO.bin  /Volumes/DSPICO/_pico/picoLoader9.bin
cp pico-loader/igm9.bin                /Volumes/DSPICO/_pico/igm9.bin
```

## Decisions logged (for context)

- **Architecture**: TWiLight-style modal IGM (load standalone arm9 binary on hotkey, take over screens, do the menu, soft-reset back). NOT the original "in-game overlay" plan. Driven by user's clarification that the clock should be shown in the menu, not over the game.
- **Settings format**: hotkey arrays use key-name strings (`["L", "R", "Start"]`) for editability in `settings.json`. Mapped via the launcher's existing `InputKey` enum.
- **Hotkey bit-width**: launcher masks each hotkey to bits 0-9 (`& 0x3FF`) before sending to loader because our arm7 patch only reads `REG_KEYINPUT`. `X`/`Y`/`Touch`/`Lid` round-trip in JSON but are silently dropped at the IPC boundary.
- **PR convention** (for `leanazulyoro/*` forks only): open ready-for-review, not draft. Assign `@leanazulyoro`. Memory note saved at `~/.claude/projects/-Users-leandroalmeida-www-pico-launcher/memory/feedback_pr_draft_override.md`.
- **`._*` macOS metadata files on SD**: removed; future copies should use `cp`/`rsync` from Terminal, not Finder.
