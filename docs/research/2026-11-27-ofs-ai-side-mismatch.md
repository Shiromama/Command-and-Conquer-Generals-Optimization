# Operation Firestorm Beta 02 base-AI side mismatch

- **Date:** 2026-11-27
- **Tasks:** T-133 (diagnosis), T-134 (separate patcher)
- **Decision:** [ADR-0028](../decisions/ADR-0028-ofs-specific-ai-patcher.md)
- **Patcher:** [`ofs-patcher/README.md`](../../ofs-patcher/README.md)

## Symptom

[VERIFIED] Operation Firestorm Beta 02's base AIs place their starting structure and then stop
progressing: they accumulate cash, build no production, and never attack. The user's live
playtest and replay showed the base GLA AI passive while its cash grew.

## Root cause

[VERIFIED] The OFS object overrides reassign the base-faction structures to the mod's new general
sides:

| Base list | Effective object side | Override file |
|---|---|---|
| `America` | `AmericaSocomGeneral` | `SocomGeneral.ini` |
| `China` | `ChinaSecretWeaponsGeneral` | `SecretWeaponGeneral.ini` |
| `GLA` | `GLAFortressGeneral` | `FortressGeneral.ini` |

`AIData.ini` and the base player templates still use the base sides. The AI's
`SkirmishBuildList` entries are therefore cross-side, and its dozer/base-expander cannot build
the structures in its own list.

## Audit matrix

The effective object side is resolved in archive order (the last object definition wins). The
audited OFS Beta 02 matrix is:

| List | Entries | OK | Remove | Normalize |
|---|---:|---:|---:|---:|
| America | 40 | 0 | 4 | 36 |
| China | 38 | 0 | 8 | 30 |
| GLA | 31 | 0 | 0 | 31 |
| AmericaAirForceGeneral | 40 | 40 | 0 | 0 |
| AmericaLaserGeneral | 17 | 17 | 0 | 0 |
| AmericaSuperWeaponGeneral | 37 | 37 | 0 | 0 |
| ChinaInfantryGeneral | 20 | 20 | 0 | 0 |
| ChinaNukeGeneral | 38 | 38 | 0 | 0 |
| ChinaTankGeneral | 38 | 38 | 0 | 0 |
| GLADemolitionGeneral | 31 | 31 | 0 | 0 |
| GLAStealthGeneral | 14 | 14 | 0 | 0 |
| GLAToxinGeneral | 14 | 14 | 0 | 0 |

Only the three **base** lists are affected. The general-specific entries in those lists are
removed; the base objects are normalized to the base side. Every per-general list is left alone.

## Fix

[VERIFIED] A data-only loose-file overlay normalizes the base objects and removes the
general-specific entries from the base lists. It does not modify `!OFS_INI.big`, `Generals.exe`,
or any unrelated file.

The validated live runs produced:

| Base AI | Live result |
|---|---|
| GLA | attacked by 6:03 |
| China | 27 structures, 70 units, 9,545 supplies, win |
| America | 17 structures, 62 units, 10,400 supplies, win |

The user then playtested the fixed copy and confirmed the previous AI issue is gone.

## Separate patcher

The data fix is delivered as a separate, opt-in OFS Beta 02 compatibility patcher; it is not
part of the general performance patcher. The tool:

- hard-gates on the exact `!OFS_INI.big` fingerprint and the audited matrix;
- generates the corrected INIs from the user's own archive (no OFS data is redistributed);
- journals install/restore with before/after hashes and backups;
- refuses stock, ShockWave, other mods and other OFS versions.

See [`ofs-patcher/README.md`](../../ofs-patcher/README.md) for the tool, generated hashes and
usage.

## Replay note

The original live replay desyncs at frame 12,800 because replay mode forces the retail
pathfinding list while the live recording used the singleplayer heap. That is a separate
replay-compatibility limitation; the first 7:06 is faithful and already showed the passive AI.
Live replays and OFS game data are not redistributed.

## Limitations

- OFS Beta 02 only; new OFS builds require a new audit and new fingerprints.
- Other mods with the same data defect are refused; only a read-only report is possible.
- The GLA generated file normalizes the nine distinct base-list objects; the earlier broad manual
  experiment changed all 55 Fortress-side lines and is not the shipped form.
