# Compatibility

Variant status, delivery channels, and the exact scope of the general and mod-specific patchers.

> **Start here:** stock Zero Hour 1.04 or ShockWave 1.201 → use the general alpha.2 patcher.
> Operation Firestorm Beta 02 → the general engine installs, but the AI fix is a separate
> mod-specific compatibility patcher; see below.
> Any other mod, multiplayer, or replay → read [Compatibility](#compatibility-at-a-glance) first.

## Compatibility at a glance

| Game variant | General performance patcher | Mod-specific patcher | Status |
|---|---|---|---|
| **Stock Zero Hour 1.04** | Alpha.2 | Not needed | **Verified (SP)** |
| **ShockWave 1.201** | Alpha.2; known `.gib` archive handling | Not needed | **Verified (SP)** |
| **Operation Firestorm Beta 02** | Alpha.2 engine installs | OFS compatibility patcher | **Verified (SP)** |
| **Other data-only mods** | May load; untested | None yet | **Untested** |
| **Multiplayer, replays, old saves** | Not supported | — | **Not supported** |

**General performance patcher** = the mod-agnostic `zh-patcher` package. **Mod-specific
patcher** = a separate, fingerprint-gated package for one exact mod version; it is not merged
into the general patcher.

**Verified (SP)** = install, restore, and singleplayer startup were verified on that variant.
It is not a gameplay, multiplayer, or replay certification. **Partial** = some pieces are
verified, but no usable package exists. **Untested** = no compatibility claim.

### Variant notes

- **Stock 1.04:** 1,914 files restored in the install/uninstall round trip; a native 1920×1080
  startup smoke passed. [Pre-release verification](log.md#2026-11-18---t-102-publish-the-windows-singleplayer-pre-release)
- **ShockWave 1.201:** 288 files restored, and a native 1920×1080 startup smoke passed.
  `Generals.exe` and `game.dat` match stock 1.04 because ShockWave is data-only; the general
  patcher materializes its known `.gib` archives as `.big`.
  [ShockWave inventory](game-inventory-shockwave.md)
- **Operation Firestorm Beta 02:** the general alpha.2 engine installs; use the separate
  [OFS compatibility patcher](../ofs-patcher/README.md) for the base-AI fix. It generates corrected
  loose INIs from the user's own `!OFS_INI.big`, journals install and restore, and refuses other
  variants. All three base AIs were verified live; the user playtest confirmed the fix.
  The general patcher stays mod-agnostic.
- **Other mods:** no certification. The engine is data-agnostic, but mod-specific AI, archive,
  or executable layouts can break assumptions. Test on a disposable copy.

## Delivery channels

The repository uses a two-tier delivery model: one general engine patcher, plus separate
patchers for specific mod versions. A mod-specific fix is never merged into the general patcher.

| Channel | Target | Contains | Download | Status |
|---|---|---|---|---|
| **General performance patcher** (`zh-patcher`) | Stock 1.04, ShockWave 1.201, compatible local mod data | Engine fixes, 33% ally-cost profile, patcher/mod overlay | [Download ZIP (21.6 MB)](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/download/v0.1.0-alpha.2/zh-patcher-0.1.0-alpha.2.zip) | Released `v0.1.0-alpha.2` |
| **OFS compatibility patcher** | Operation Firestorm Beta 02 only, exact file fingerprint | Base-faction AI side normalization | [Source and usage](../ofs-patcher/README.md) | Released (source) |
| **Source tree / custom build** | Developers and testers | Opt-in switches, experiments, diagnostics | [Build from source](../engine/README.md) | Not a separate download |
| **External component** | Stock/ShockWave | `d3d8to9` wrapper | [Wrapper notes](experiments/EXP-006-d3d8to9-wrapper.md) | Optional; not installed |

The general patcher does not include mod-specific AI fixes, the 66% benchmark, or the visual
trades. Those stay source-only or move to a mod-specific patcher.
