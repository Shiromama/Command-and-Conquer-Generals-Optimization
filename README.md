# Zero Hour Patch Catalog

**Engine patches, mod compatibility notes, and reversible installers for Command & Conquer:
Generals Zero Hour.**

EA has not endorsed and does not support this product.

This repository is a curated catalog of patches for the Zero Hour engine, based on the
[TheSuperHackers/GeneralsGameCode](https://github.com/TheSuperHackers/GeneralsGameCode) fork of
EA's released engine source. Each entry records what the patch changes, the game variant it was
verified against, which delivery channel it belongs to, and where the evidence lives. The
catalog is deliberately conservative: a patch tested only on stock data is not labelled
mod-compatible, and a source experiment is not labelled a general-patcher feature.

The current general patcher is a **singleplayer alpha**. Multiplayer, replays, existing saves,
and community mods other than ShockWave remain uncertified.

**Current general patcher:** `v0.1.0-alpha.2` · Windows · unsigned · system Direct3D 8.

[**Download the general patcher (ZIP, 21.6 MB)**](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/download/v0.1.0-alpha.2/zh-patcher-0.1.0-alpha.2.zip)
· [Release notes and checksum](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/tag/v0.1.0-alpha.2)
· [Build from source](engine/README.md)

> **Start here:** stock Zero Hour 1.04 or ShockWave 1.201 → use the general alpha.2 patcher.
> Operation Firestorm Beta 02 → the general engine installs, but the AI fix is a separate
> mod-specific overlay until its patcher ships.
> Any other mod, multiplayer, or replay → read [Compatibility](#compatibility-at-a-glance) first.

## Compatibility at a glance

| Game variant | General performance patcher | Mod-specific patcher | Status |
|---|---|---|---|
| **Stock Zero Hour 1.04** | Alpha.2 | Not needed | **Verified (SP)** |
| **ShockWave 1.201** | Alpha.2; known `.gib` archive handling | Not needed | **Verified (SP)** |
| **Operation Firestorm Beta 02** | Alpha.2 engine installs | OFS compatibility patcher planned; manual overlay now | **Partial** |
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
  startup smoke passed. [Pre-release verification](docs/log.md#2026-11-18---t-102-publish-the-windows-singleplayer-pre-release)
- **ShockWave 1.201:** 288 files restored, and a native 1920×1080 startup smoke passed.
  `Generals.exe` and `game.dat` match stock 1.04 because ShockWave is data-only; the general
  patcher materializes its known `.gib` archives as `.big`.
  [ShockWave inventory](docs/game-inventory-shockwave.md)
- **Operation Firestorm Beta 02:** the general alpha.2 engine installs, but the base AI stalls
  until the faction sides are normalized. GLA, China, and America base AIs were verified live
  with the manual overlay; the separate fingerprint-gated OFS patcher is planned, not packaged.
  The general patcher stays mod-agnostic.
- **Other mods:** no certification. The engine is data-agnostic, but mod-specific AI, archive,
  or executable layouts can break assumptions. Test on a disposable copy.

## Delivery channels

The repository uses a two-tier delivery model: one general engine patcher, plus separate
patchers for specific mod versions. A mod-specific fix is never merged into the general patcher.

| Channel | Target | Contains | Download | Status |
|---|---|---|---|---|
| **General performance patcher** (`zh-patcher`) | Stock 1.04, ShockWave 1.201, compatible local mod data | Engine fixes, 33% ally-cost profile, patcher/mod overlay | [Download ZIP (21.6 MB)](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/download/v0.1.0-alpha.2/zh-patcher-0.1.0-alpha.2.zip) | Released `v0.1.0-alpha.2` |
| **Mod-specific compatibility patcher** | One exact mod + version, verified by file fingerprints | Only the compatibility fixes for that mod | Not released | Planned; OFS Beta 02 first |
| **Source tree / custom build** | Developers and testers | Opt-in switches, experiments, diagnostics | [Build from source](engine/README.md) | Not a separate download |
| **External component** | Stock/ShockWave | `d3d8to9` wrapper | [Wrapper notes](docs/experiments/EXP-006-d3d8to9-wrapper.md) | Optional; not installed |

The general patcher does not include mod-specific AI fixes, the 66% benchmark, or the visual
trades. Those stay source-only or move to a mod-specific patcher.

### Adding a mod-specific patcher

A new patcher must:

1. target one exact mod version and verify its file fingerprints before writing;
2. keep its own journal, backup, and uninstall path;
3. never modify `.big` archives — use a loose overlay or a versioned copy;
4. leave unknown mods read-only or require explicit opt-in;
5. be validated live on that mod version, not only on stock or ShockWave;
6. be listed in the compatibility table and the delivery channels table.

The current Operation Firestorm work is the template: the general alpha.2 engine installs, while
the OFS AI side-normalization remains a manual overlay until its patcher is packaged.

<!-- Legacy anchors kept for historical BOARD/log links. -->
<a id="quick-start"></a>

## Install the general patcher

1. Close Zero Hour and any mod launcher. Make a writable copy of your compatible Zero Hour
   installation.
2. Extract the entire patcher ZIP ([download the
   ZIP](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/download/v0.1.0-alpha.2/zh-patcher-0.1.0-alpha.2.zip))
   into a separate folder. Open `Patcher.cmd`, select your game copy, and choose **Install**.
3. Open `Generals.exe` from the patched copy and start a singleplayer skirmish.
4. To restore the original files, close the game, open `Patcher.cmd`, select the same copy, and
   choose **Uninstall**.

> **The general patcher ships the 33% ally-cost profile, not the 66% benchmark.** At 33% the
> Last Stand benchmark replay resolves around frame 8,400, before the heavy window. The 66%
> configuration and visual-trade switches are source/playtest options. The general patcher uses
> system Direct3D 8 and does not install `d3d8to9`.

## Patch catalog

The catalog separates **general-patcher features** from **mod-specific fixes**, then splits the
rest into source-only, test-only, external, and rejected work. A row is labelled with the
narrowest variant or build scope it was verified against.

> **Patch format.** [`current-engine.patch`](engine/patches/current-engine.patch) is the
> cumulative source patch. The other files in `engine/patches/` are historical snapshots, not a
> stack: they overlap and do not apply as a chain. `T-130-ally-cost-33.patch` is applied only
> when preparing the alpha general-patcher package. See [patch layout](engine/patches/README.md) and
> [ISSUE-0015](docs/issues/ISSUE-0015-engine-patch-series-not-reproducible.md).

### In the general performance patcher (alpha.2)

| Patch | What it changes | Applies to | Evidence |
|---|---|---|---|
| **33% ally-congestion price** (T-130) | Charges one third of the retail ally-congestion price. Group routes simplify and re-plan less; the battle outcome changes. | Stock 1.04 · ShockWave 1.201 (SP) | [Congestion-price note](docs/research/2026-11-25-last-stand-congestion-price.md) |
| **Group pathfinding stack** (T-110/T-111/T-125/T-126/T-127) | Collision-aware group route cache, width-6 group kernel, and per-search unit memo. | Stock · ShockWave (SP) | [Last Stand result](docs/research/2026-11-25-last-stand-congestion-price.md) |
| **Guard-range floor** (T-081) | Human-owned stock units use their usable automatic weapon range for the guard ring and acquisition. AI, network, and replay keep the legacy path. | Stock · ShockWave (human SP) | [Guard-range experiment](docs/experiments/EXP-030-guard-range-runtime.md) |
| **Weapon-fire recoil fix** (T-081) | Rebuilds recoil storage before indexing it, preventing an empty-vector crash when a unit fires. | Stock · ShockWave (SP) | [ISSUE-0087](docs/issues/ISSUE-0087-weapon-fire-recoil-null.md) |
| **Skirmish game speed** (T-089) | The Game Speed slider controls the simulation tick rate; the render FPS cap remains separate. | Stock · ShockWave (SP) | [Patcher guide](patcher/README.md#changes-in-this-build) |
| **Windowed / Alt+Tab path** (T-089/T-105) | Opens windowed by default; `play` uses borderless 1920×1080 to avoid the exclusive-fullscreen device reset that crashed the retail game. | Stock · ShockWave (SP) | [ISSUE-0011](docs/issues/ISSUE-0011-shockwave-alt-tab-null-texture-crash.md) |
| **Reversible patcher + mod overlay** (T-080/T-082) | Journaled install/verify/uninstall/recover; imports prepared folders and `.big`/`.gib`/`.zbig` files in an ordered list. | Recognized Zero Hour copies with local mod data | [Patcher guide](patcher/README.md) |

### In the source tree

These changes are in the tracked source or require a source build. The general-patcher release
notes describe only the rows above as general-patcher features.

| Patch / switch | What it changes | Applies to | Availability | Evidence |
|---|---|---|---|---|
| **66% ally-congestion price** (T-112) | Benchmark configuration: 30.06 ms / 33.3 FPS in the 481-frame heavy window. Deterministic, but changes the battle. | Stock · ShockWave | Opt-in | [Congestion-price note](docs/research/2026-11-25-last-stand-congestion-price.md) |
| **Three visual trades** (T-112) | Skips occluded-object rendering, volumetric shadows, and particles; 29.01 ms / 34.5 FPS with the 66% price. | Stock · ShockWave | Opt-in | [Congestion-price note](docs/research/2026-11-25-last-stand-congestion-price.md) |
| **Debris broadphase** (T-043) | 3D bounding-sphere early-out keeps every collision while cutting pair-build cost; `ZH_DEBRIS_BROADPHASE=1` is the current default. `ZH_DEBRIS_PAIR_FILTER` (physics change, off) and `ZH_COSMETIC_PARTITION` (blunt skip) are fallbacks. | Source builds | Current default | [EXP-011](docs/experiments/EXP-011-broadphase-correctness.md) |
| **Scene distance cull** (T-021) | `ZH_DRAWDIST` distance cull; draw 27.3 → 18.1 ms at distance 400. | Source builds | Opt-in | [EXP-002](docs/experiments/EXP-002-scene-distance-cull.md) |
| **Shadow culls** (T-030) | `ZH_SHADOWDIST` and `ZH_SHADOWSIZE` shadow distance/size culls. | Source builds | Opt-in | [EXP-005](docs/experiments/EXP-005-screen-size-shadow-lod.md) |
| **Debris / hulk budgets** (T-041) | `ZH_DEBRIS_PER_FRAME` and `ZH_HULK_PER_FRAME` keep fewer cosmetic objects; fallback, not the default. | Source builds | Opt-in fallback | [Engine notes](engine/README.md#patches) |
| **Adapter selection** (T-039) | `ZH_ADAPTER` chooses by DXGI dedicated VRAM; no-op on a one-adapter Direct3D 8 system. | Source builds | Opt-in | [Engine notes](engine/README.md#patches) |
| **DPI awareness** (T-023) | Per-monitor DPI awareness before window creation; fixes 1536×864 virtualization at 125% scaling. | Source builds | Current source | [Engine notes](engine/README.md#patches) |
| **Deploy guard / group relax** (T-116/T-117) | `ZH_DEPLOY_GUARD_HOLD`, `ZH_DEPLOYED_AVOID`, `ZH_LONG_RANGE_VISION`, and `ZH_GROUP_START_RELAX`; experimental AI fixes, not packaged. | Source builds | Experimental | [Deploy/guard design](docs/research/2026-11-22-deploy-guard-long-range-vision.md) · [Group failures](docs/research/2026-11-21-last-stand-group-path-failures.md) |
| **Optional LTCG build** (T-052) | Link-time code generation; −3.6% median on the 1,000-unit scene and −13.6% p95 in the 5-cycle stress run. | Source builds | Build option | [EXP-010](docs/experiments/EXP-010-ltcg-build.md) |

### Mod-specific patchers and overlays

| Fix / overlay | What it changes | Target | Delivery | Status |
|---|---|---|---|---|
| **OFS AI side normalization** (T-133/T-134) | Normalizes the base America/China/GLA build lists in `AIData.ini` and the base-structure side assignments in `SecretWeaponGeneral.ini`, `SocomGeneral.ini`, and `FortressGeneral.ini`, so the base AI build lists can build them. | Operation Firestorm Beta 02 only | Manual overlay now; OFS patcher planned | Verified live for all three base AIs; not packaged |
| **OFS guard scope** (T-135) | Chaos Cannon (`Nuke_ChinaVehicleInfernoCannon`) guard ring vs outer chase. The ring is an inner acquisition/return area, not a firing cap; the 120% upgrade ring refresh remains open. | Operation Firestorm Beta 02 only | None; research only | Open; not a patch |

The planned OFS patcher is fingerprint-gated by design; the current overlay is a manual,
version-specific test fix and must not be applied to other OFS versions or other mods. The
standalone OFS patcher is still in progress; its research notes and live replays are not part
of the public alpha. The general patcher remains mod-agnostic.

### Test-only instrumentation

These are not player-facing patches and are excluded from the general patcher:

- `T-015` frame logger and benchmark harness (`ZH_PERF_LOG`, `ZH_MAP`, `ZH_STRESS`, `ZH_PERF_SPLIT`)
- `T-036` ShockWave nuke/destruction stress (`ZH_NUKEFX`, `ZH_NUKEFX_INTERVAL`)
- `T-047` debris/draw and client-phase diagnostics (`ZH_DEBRIS_LOG`, `ZH_PERF_SPLIT`)
- `T-051` frame attribution (`ZH_ATTR_LOG`, `ZH_ATTR_SAMPLE`)
- `T-110` group route cache probe

See [patch layout](engine/patches/README.md) and [benchmark tooling](tools/benchmark-entity-heavy.ps1).

### External optional component

| Component | What it changes | Applies to | Status |
|---|---|---|---|
| [**d3d8to9 v1.16.0**](docs/experiments/EXP-006-d3d8to9-wrapper.md) | Routes native Direct3D 8 to Direct3D 9. On the test laptop it selected the GTX 1650 Ti instead of the Intel UHD: heavy 46.9 → 36.8 ms, draw 12.6 → 4.5 ms, exact reference replay. | Stock · ShockWave | Not installed by the general patcher |

### Measured and rejected

These were real candidates that did not survive controlled measurement. They are listed so the
same work is not repeated.

| Change | Measured result | Why it was not kept |
|---|---|---|
| Group route cache TTL 24 | 42.9 ms vs 36.8 | 21-frame-old routes diverge; the 292 misses are necessary work |
| Search cap 10,000 | 45.0 ms; 2,331 commands | Capped searches are re-issued; retry storm |
| Admissible heuristic | 56.6 ms; +62% expansions | The retail overestimate is load-bearing |
| Render-thread overlap | 37.2 ms vs 39.2 control | Still above the 36.8 fast-regime baseline; draw is CPU-bound and contends with logic |
| Shadow-map renderer | 14% slower median | The stencil path is faster |
| Triple buffering | +0.08 ms | No measurable gain |

<a id="performance-findings"></a>
<a id="above-30-fps-in-the-1000-unit-last-stand-window"></a>

## Evidence: the Last Stand benchmark

[VERIFIED] A 481-frame heavy window (frames 16,919–17,399 of a 17,402-frame replay, 1,000 units,
1920×1080) runs at **30.1 ms / 33.3 FPS** with the opt-in 66% ally-congestion price, and
**29.0 ms / 34.5 FPS** when the three visual trades are added. The same build measured
**36.8 ms / 27.2 FPS** with full visuals on the GTX 1650 Ti, and **46.9 ms / 21.3 FPS** on the
native Direct3D 8 / Intel path in the matched A/B pair.

![Last Stand heavy-window frame time by configuration](docs/assets/last-stand-heavy-window.svg)

| Configuration | Mean | FPS | Logic | Path | Draw | Replay |
|---|---:|---:|---:|---:|---:|---|
| Native D3D8 (Intel iGPU), full visuals | 46.9 ms | 21.3 | 32.9 ms | — | 12.6 ms | reference CRC |
| `d3d8to9` (GTX 1650 Ti), full visuals | 36.8 ms | 27.2 | 31.0 ms | 14.7 ms | 4.5 ms | reference CRC |
| + ally congestion price 66% | 30.1 ms | 33.3 | 25.5 ms | 9.7 ms | — | completes; different CRC |
| + ally 66% and visual trades | **29.0 ms** | **34.5** | 25.4 ms | 9.8 ms | 2.3 ms | best measured; different CRC |

The heavy-window gate is a mean frame time; FPS is `1000 / mean`. `Path` is the pathfinding time
inside logic. The reference replay is CRC `04C62655` with 983 commands; the 66% configuration is
deterministic at CRC `695F3403` with 523 commands and still reaches frame 17,402. The three
visual trades skip occluded-object rendering, volumetric shadows, and particle rendering. Both
profiles are opt-in.

These are controlled runs on one laptop, not a retail-vs-patched comparison. All use AA off and
Low detail (the project's performance profile); "full visuals" means the three visual-trade
switches are off, not High detail. The fixed-work calibration varies up to 1.43× between
sessions, so small deltas are noise. The 29.0 ms run was 2.3% faster-calibrated than the
36.8 ms baseline; at matched calibration the gain is about 19%.
[Full result and limitations](docs/research/2026-11-25-last-stand-congestion-price.md) ·
[Hardware](docs/environment.md#5-host-hardware-target-machine)

The **downloadable alpha ships the 33% profile**, not the 66% benchmark row above. At 33% the
benchmark replay resolves around frame 8,400, before the heavy window, so the general patcher
does not claim the 29.0 ms / 34.5 FPS result. The 66% value and the visual trades remain source/playtest
configurations.

### What moved the needle

- **Route the game to the discrete GPU.** [VERIFIED] Native Direct3D 8 exposes only the Intel
  UHD adapter on this hybrid laptop. The optional `d3d8to9` v1.16.0 wrapper routes the same
  build to the GTX 1650 Ti: heavy 46.9 → 36.8 ms, draw 12.6 → 4.5 ms, exact reference replay.
  The wrapper is not installed by the general patcher.
  [GPU path](docs/experiments/EXP-006-d3d8to9-wrapper.md)
- **Charge less for ally congestion.** [VERIFIED] `ZH_ALLY_COST_PCT=66` cuts pathfinding from
  14.7 to 9.7 ms/frame and heavy from 36.8 to 30.1 ms, deterministically. It changes group
  routing and the battle, so it stays an opt-in gameplay trade.
  [Congestion-price note](docs/research/2026-11-25-last-stand-congestion-price.md)
- **Skip three visual passes.** [VERIFIED] `ZH_SKIP_OCCLUDED`, `ZH_SKIP_VOLUMETRIC`, and
  `ZH_SKIP_PARTICLES` cut draw from 4.5 to 2.3 ms and combine with the congestion price for the
  29.0 ms result. Logic is unchanged by these switches; they are a visual trade.
- **Earlier source work.** A 512-slot group route cache, a width-6 path kernel, and a
  per-search unit memo made the 1,000-unit replay affordable before the congestion price. These
  are in the source tree and in the measured baseline.

### Where the time goes

At 36.8 ms, logic is 31.0 ms (84%) including 14.7 ms of pathfinding (40%); client is 5.3 ms
(14%) including 4.5 ms of draw (12%). The path budget is about 20 ordinary, closest, and attack
searches per frame at 500–700 µs each, with 0% exact repeats within 20 frames. The group kernel
is only 0.51 ms/frame (3.4% of path time), so caching or prefetching group searches cannot close
the gap. The heavy mean is also a tail problem: 49 of 481 frames carry 22–23% of the time, and the
worst frames contain a single 49–50 ms search.

### Graphics settings

[VERIFIED] Separately from the code patches, switching from 8× anti-aliasing and High detail to
AA off and Low detail reduced frame times in both test scenes: stock 1,000 tanks 21.86 → 6.47 ms
median (p95 27.12 → 8.26), and ShockWave five 1,000-unit spawn/nuke cycles 8.62 → 4.33 ms median
(p95 177.37 → 61.59). Both comparisons used the same rebuilt engine with the render cap
disabled; stock used system Direct3D 8 and ShockWave used `d3d8to9`. This is a settings result,
not a patch.
[Setup and full results](docs/experiments/EXP-013-original-vs-optimized.md#5-uncapped-re-run-t-058--the-definitive-numbers) ·
[Test hardware](docs/environment.md)

<a id="why-shockwave-and-last-stand"></a>

### Benchmark fixtures and attribution

[VERIFIED] ShockWave is a data-only mod on the stock Zero Hour 1.04 engine: its `game.dat` and
`Generals.exe` hashes match vanilla, so the benchmark runs mod data through the rebuilt engine.
The Last Stand benchmark uses a community 350×200, 1-vs-7 survival map with narrow lanes and
continuous scripted group orders, plus a 29:23 replay (1 human vs 7 Hard armies, 52,902 logic
frames). It is a deliberate worst case, not an average frame rate.

| Fixture | What it is | Credit / provenance | Redistributed? |
|---|---|---|---|
| ShockWave 1.201 | Data-only community mod on Zero Hour 1.04 | [SWR Productions](https://www.moddb.com/mods/cc-shockwave) | No |
| Last Stand map | 350×200, 1-vs-7 community survival map | **KhianVictory** (Khian Victory D. Calderon), per the map's `Map.str` and [C&C Labs](https://www.cnclabs.com/downloads/details/2668/) | No |
| Last Stand replay | 52,902-frame, 1 human vs 7 Hard | User-recorded; map checksum `B44EACE8`, map SHA-256 `20BAD834…ED41` | No |

**Disclaimer.** Command & Conquer, Generals, Zero Hour, ShockWave, Operation Firestorm, and the
Last Stand map are the property of their respective owners. This is an unofficial fan project
and is not affiliated with or endorsed by EA, SWR Productions, the Operation Firestorm authors,
or the map author. The repository and patcher packages do not include the mods, map, replay, or
extracted game assets; obtain them from their authors and follow their terms. The benchmark numbers are specific to ShockWave
1.201, Zero Hour 1.04, this map/replay, and the stated settings; other versions, maps, and
hardware will differ. The replay was recorded on a patched engine and standard playback still
diverges in places ([ISSUE-0108](docs/issues/ISSUE-0108-last-stand-replay-sync.md)); mod
compatibility is not certified.

## Repository map

| Path | What is there |
|---|---|
| [`engine/patches/`](engine/patches/README.md) | Cumulative source patch and historical per-task snapshots. Not a stack. |
| [`engine/rejected/`](engine/rejected/T-035/README.md) | Rejected prototypes kept for the record. |
| [`patcher/`](patcher/README.md) | General performance patcher and mod overlay; mod-specific patchers are separate (planned). |
| [`docs/`](docs/INDEX.md) | Evidence, experiments, issues, decisions, and project state. |
| [`tools/`](tools/) | Benchmarks, staging, patching, and analysis scripts. |
| [`artifacts/`](artifacts/README.md) | Local, gitignored evidence. Not part of the repository. |

## Contributing a patch

A catalog entry should state:

1. the patch file and the exact engine revision it applies to;
2. the game variant and version it was tested against;
3. whether it belongs in the general patcher, a mod-specific patcher, source-only, or test-only;
4. for a mod-specific patch, the exact mod version and file fingerprints;
5. whether it changes simulation, rendering, input, or only tooling;
6. the install/restore, replay, or benchmark evidence.

Open an issue with the patch and evidence before adding a compatibility claim. Do not add a
variant to the compatibility table without a test on that variant, and do not put a
mod-specific fix in the general patcher.

## Source, build, and verification

- [Engine build instructions](engine/README.md) and [patch layout](engine/patches/README.md)
- [Patcher usage and recovery](patcher/README.md)
- [Documentation index](docs/INDEX.md), [current project state](docs/state.json), and
  [contributor instructions](AGENTS.md)
- [Licenses and upstream attribution](LICENSE.md)
- [Full benchmark experiment](docs/experiments/EXP-013-original-vs-optimized.md)

Verify the documentation with `python tools/check_docs.py`.

## Development disclosure

This project was developed with assistance from Codex and OpenCode. The
[`.opencode` session notes](.opencode/continuity.md) document development decisions,
verification results, and remaining work.

## Licenses

The engine patches are GPLv3-or-later with EA's additional terms; the standalone patcher is
GPLv3 only. See [LICENSE.md](LICENSE.md) and the upstream
[GeneralsGameCode](https://github.com/TheSuperHackers/GeneralsGameCode) project.
