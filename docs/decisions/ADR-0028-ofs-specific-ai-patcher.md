# ADR-0028: Ship the OFS AI fix as a separate fingerprint-gated patcher

- **Status:** Accepted
- **Date:** 2026-11-27
- **Deciders:** lead, user
- **Related:** T-133, T-134, [research](../research/2026-11-27-ofs-ai-side-mismatch.md),
  [`ofs-patcher/README.md`](../../ofs-patcher/README.md)

## Context

[VERIFIED] Operation Firestorm Beta 02 reassigns the base America/China/GLA structures to its
new general sides in the object INI overrides, while `AIData.ini` and the base player templates
keep the base sides. The base AI build lists are cross-side: the AI places its starting structure
and then cannot build the rest.

A universal "rewrite any cross-side build-list entry" rule in the main patcher could silently
change other mods, other OFS versions, stock, or ShockWave. The OFS fix is a data compatibility
fix, not an engine feature, and the main patcher is intentionally mod-agnostic.

## Decision

Ship the OFS fix as a **separate, opt-in OFS Beta 02 compatibility patcher**. It:

- hard-gates on the exact OFS Beta 02 archive fingerprint and the audited base/per-general list
  matrix;
- generates the corrected loose `Data/INI` files from the user's own `!OFS_INI.big`;
- journals install and restore, backing up any replaced loose file and verifying hashes;
- refuses stock, ShockWave, other mods and other OFS versions, and is read-only for unknown
  layouts;
- never modifies the archive, `Generals.exe`, or unrelated files.

The main patcher remains the mod-agnostic engine installer.

## Consequences

### Positive

- No cross-mod data rewrite risk.
- The user's own archive is the source; no mod data is redistributed.
- Reversible, version-specific, and clearly scoped.
- All three base AIs were verified live before publication.

### Negative / risks

- A second package must be maintained and versioned.
- New OFS releases/patches need a fresh audit and fingerprints; the old patcher refuses them.
- Other mods with the same defect only get a read-only report.
- The OFS patcher is data-only relative to the engine; the general patcher still provides the
  engine install.
