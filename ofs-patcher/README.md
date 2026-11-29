# OFS Beta 02 AI compatibility patcher

Standalone, read-mostly Windows PowerShell 5.1 tool that fixes the Operation Firestorm
(OFS) Beta 02 AI defect in the user's own game folder. It is **separate from the main
patcher** by decision [ADR-0028](../docs/decisions/ADR-0028-ofs-specific-ai-patcher.md) and
is not mod-agnostic: it only ever writes for one exact archive fingerprint.

## The defect

[VERIFIED] OFS Beta 02 overrides the base-faction structures to the new general sides in
`Data/INI/Object/*.ini` (`GLAFortressGeneral`, `ChinaSecretWeaponsGeneral`,
`AmericaSocomGeneral`) while `AIData.ini` keeps the base `SkirmishBuildList` sides. The
base AI therefore cannot build the structures in its own list: it places one structure,
stalls, and never attacks. Background and the full audit:
[`docs/research/2026-11-27-ofs-ai-side-mismatch.md`](../docs/research/2026-11-27-ofs-ai-side-mismatch.md).

The fix is **data only**:

| Base list | Before | After |
|---|---|---|
| `America` | 40 entries, 36 cross-side, 4 general structures | 36 entries, all `Side = America` |
| `China` | 38 entries, 30 cross-side, 8 general structures | 30 entries, all `Side = China` |
| `GLA` | 31 entries, 31 cross-side | 31 entries, all `Side = GLA` |

Only the three base lists change. Every per-general list and every general-specific
object is left untouched.

## Supported version (hard gate)

| File | Bytes | SHA-256 |
|---|---:|---|
| `!OFS_INI.big` | 25,781,128 | `7FB9CD45F5D1C484E66E4382BFD7E637B7BFCDA441EBE7B1D5C5AE1264F13ECA` |

`-Install` additionally requires the audited list matrix (America 40 / 36 normalize /
4 remove, China 38 / 30 / 8, GLA 31 / 31 / 0, and all twelve lists present with every
per-general list clean). Stock Zero Hour, ShockWave, other mods and other OFS builds never
match and are refused before anything is written.

## Usage

```powershell
# read-only: fingerprint + base/per-general list matrix
powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 `
  -GameDir "game\operation-firestorm" -Audit

# write a corrected tree (Data\INI\Default + Data\INI\Object) to a folder; game untouched
powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 `
  -GameDir "game\operation-firestorm" -Generate "artifacts\ofs-ai-fix"

# journaled loose-file overlay in the game folder
powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 `
  -GameDir "game\operation-firestorm" -Install

# undo: restore the backups / delete the files Install added
powershell -NoProfile -ExecutionPolicy Bypass -File .\ofs-patcher\OfsPatcher.ps1 `
  -GameDir "game\operation-firestorm" -Restore
```

`OfsPatcher.cmd` runs the same script with `-NoProfile -ExecutionPolicy Bypass`, forwards
all arguments, and pauses. With no `-GameDir` the script prompts for the folder.

Exit codes: `0` success, `2` refusal/precondition failure, `1` unexpected error.

### Actions

| Action | Writes | Gate |
|---|---|---|
| `-Audit` | nothing (temporary folder outside the game dir) | exact fingerprint, or `-AllowUnknown` |
| `-Generate <outdir>` | `<outdir>\Data\INI\...` | exact fingerprint, or `-AllowUnknown` |
| `-Install` | the four loose files + `.ofs-ai-fix\` | exact fingerprint **and** known matrix |
| `-Restore` | restores backups, removes `.ofs-ai-fix\` | journal + unchanged installed files |

`-AllowUnknown` permits `-Audit` and `-Generate` on an unrecognized layout; it never
permits `-Install`.

## What Install writes

Targets (relative to the game folder):

```
Data/INI/Default/AIData.ini
Data/INI/Object/FortressGeneral.ini
Data/INI/Object/SecretWeaponGeneral.ini
Data/INI/Object/SocomGeneral.ini
```

Only the files whose content actually changes are installed. `!OFS_INI.big`,
`Generals.exe`, every other archive and every unrelated file are never opened for
writing.

Journal and backups:

```
<game>\.ofs-ai-fix\journal.json                 JSON: tool, game_dir, archive size/hash,
                                                per-file path / existed / before_sha256 /
                                                after_sha256 / backup
<game>\.ofs-ai-fix\backup\<relative path>       byte copy of any replaced loose file
```

`-Restore` first re-hashes every installed file. If any file is missing or no longer
matches the recorded `after_sha256`, it refuses and changes nothing; otherwise it
restores the backup (or deletes the file when it did not exist before), verifies the
restored `before_sha256`, and removes the journal and backup folder.

## Generated output

For the exact OFS Beta 02 archive the generator reproduces the file that was validated
in-game on the playtest copy (China and America):

| File | SHA-256 |
|---|---|
| `Data/INI/Default/AIData.ini` | `B0A247741AC9A7DAD99DE6A30D329BB41672EFF91FE6C3F10F00018610D74230` |
| `Data/INI/Object/SecretWeaponGeneral.ini` | `56EA150DB10CC3108A924358F75941FD7BBDD36E3BE94342E98C187F0FFFFA0C` |
| `Data/INI/Object/SocomGeneral.ini` | `A8EBE815DE3D2E707E58472140B964A89C81E87FACE2DA0B873CD139096055CB` |
| `Data/INI/Object/FortressGeneral.ini` | `83D340329D54C9979352C2A3BA8B3CB0552AC84757692E4EA42DF9BBC30707B5` |

The GLA file normalizes only the **9 distinct base GLA structures** (9 `Side = GLA`
lines). That is deliberately narrower than the earlier broad manual experiment that
changed all 55 `GLAFortressGeneral` lines, so its hash differs from that file. The other
30 object INIs are written byte-identical to the archive.

Generation and installation both self-check the result: the fixed tree is re-parsed and
must show America 36, China 30 and GLA 31 fully consistent, with every per-general list
unchanged.

## Implementation notes

- `!OFS_INI.big` is a standard EA `BIGF` archive: 4-byte magic, total size (little-endian
  in this file, validated against the real length), big-endian entry count and header
  size, then big-endian `offset`/`size` plus a zero-terminated name per entry. The reader
  mirrors `tools/big-archive.py`.
- Object INI files are applied in archive order; the last `Object` definition wins, which
  is how the effective `Side` is resolved.
- Text is read and written as ISO-8859-1 so untouched bytes and CRLF line endings
  round-trip exactly.
- No Python, no network, no game binaries: everything is derived from the user's own
  archive.

## Limits

- OFS Beta 02 only (exact fingerprint). New OFS releases need a new audit and new
  fingerprints; this tool refuses them.
- It does not fix other mods with the same data defect; they only get a read-only report.
- Loops that are not a recognized general-side override are reported as "unclassified"
  and left untouched; `-Install` refuses if any exist.
- `-Restore` refuses a modified install by design; resolve the file manually first.
- Empty `Data\INI\Object` folders may remain after `-Restore`.
