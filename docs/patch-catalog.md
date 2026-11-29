# Patch catalog

What each patch changes, which delivery class it belongs to, and where the evidence lives. The short README links here instead of showing every row.

The catalog separates **general-patcher features** from **mod-specific fixes**, then splits the
rest into source-only, test-only, external, and rejected work. A row is labelled with the
narrowest variant or build scope it was verified against.

> **Patch format.** [`current-engine.patch`](../engine/patches/current-engine.patch) is the
> cumulative source patch. The other files in `engine/patches/` are historical snapshots, not a
> stack: they overlap and do not apply as a chain. `T-130-ally-cost-33.patch` is applied only
> when preparing the alpha general-patcher package. See [patch layout](../engine/patches/README.md) and
> [ISSUE-0015](issues/ISSUE-0015-engine-patch-series-not-reproducible.md).

### In the general performance patcher (alpha.2)

| Patch | What it changes | Applies to | Evidence |
|---|---|---|---|
| **33% ally-congestion price** (T-130) | Charges one third of the retail ally-congestion price. Group routes simplify and re-plan less; the battle outcome changes. | Stock 1.04 · ShockWave 1.201 (SP) | [Congestion-price note](research/2026-11-25-last-stand-congestion-price.md) |
| **Group pathfinding stack** (T-110/T-111/T-125/T-126/T-127) | Collision-aware group route cache, width-6 group kernel, and per-search unit memo. | Stock · ShockWave (SP) | [Last Stand result](research/2026-11-25-last-stand-congestion-price.md) |
| **Guard-range floor** (T-081) | Human-owned stock units use their usable automatic weapon range for the guard ring and acquisition. AI, network, and replay keep the legacy path. | Stock · ShockWave (human SP) | [Guard-range experiment](experiments/EXP-030-guard-range-runtime.md) |
| **Weapon-fire recoil fix** (T-081) | Rebuilds recoil storage before indexing it, preventing an empty-vector crash when a unit fires. | Stock · ShockWave (SP) | [ISSUE-0087](issues/ISSUE-0087-weapon-fire-recoil-null.md) |
| **Skirmish game speed** (T-089) | The Game Speed slider controls the simulation tick rate; the render FPS cap remains separate. | Stock · ShockWave (SP) | [Patcher guide](../patcher/README.md#changes-in-this-build) |
| **Windowed / Alt+Tab path** (T-089/T-105) | Opens windowed by default; `play` uses borderless 1920×1080 to avoid the exclusive-fullscreen device reset that crashed the retail game. | Stock · ShockWave (SP) | [ISSUE-0011](issues/ISSUE-0011-shockwave-alt-tab-null-texture-crash.md) |
| **Reversible patcher + mod overlay** (T-080/T-082) | Journaled install/verify/uninstall/recover; imports prepared folders and `.big`/`.gib`/`.zbig` files in an ordered list. | Recognized Zero Hour copies with local mod data | [Patcher guide](../patcher/README.md) |

### In the source tree

These changes are in the tracked source or require a source build. The general-patcher release
notes describe only the rows above as general-patcher features.

| Patch / switch | What it changes | Applies to | Availability | Evidence |
|---|---|---|---|---|
| **66% ally-congestion price** (T-112) | Benchmark configuration: 30.06 ms / 33.3 FPS in the 481-frame heavy window. Deterministic, but changes the battle. | Stock · ShockWave | Opt-in | [Congestion-price note](research/2026-11-25-last-stand-congestion-price.md) |
| **Three visual trades** (T-112) | Skips occluded-object rendering, volumetric shadows, and particles; 29.01 ms / 34.5 FPS with the 66% price. | Stock · ShockWave | Opt-in | [Congestion-price note](research/2026-11-25-last-stand-congestion-price.md) |
| **Debris broadphase** (T-043) | 3D bounding-sphere early-out keeps every collision while cutting pair-build cost; `ZH_DEBRIS_BROADPHASE=1` is the current default. `ZH_DEBRIS_PAIR_FILTER` (physics change, off) and `ZH_COSMETIC_PARTITION` (blunt skip) are fallbacks. | Source builds | Current default | [EXP-011](experiments/EXP-011-broadphase-correctness.md) |
| **Scene distance cull** (T-021) | `ZH_DRAWDIST` distance cull; draw 27.3 → 18.1 ms at distance 400. | Source builds | Opt-in | [EXP-002](experiments/EXP-002-scene-distance-cull.md) |
| **Shadow culls** (T-030) | `ZH_SHADOWDIST` and `ZH_SHADOWSIZE` shadow distance/size culls. | Source builds | Opt-in | [EXP-005](experiments/EXP-005-screen-size-shadow-lod.md) |
| **Debris / hulk budgets** (T-041) | `ZH_DEBRIS_PER_FRAME` and `ZH_HULK_PER_FRAME` keep fewer cosmetic objects; fallback, not the default. | Source builds | Opt-in fallback | [Engine notes](../engine/README.md#patches) |
| **Adapter selection** (T-039) | `ZH_ADAPTER` chooses by DXGI dedicated VRAM; no-op on a one-adapter Direct3D 8 system. | Source builds | Opt-in | [Engine notes](../engine/README.md#patches) |
| **DPI awareness** (T-023) | Per-monitor DPI awareness before window creation; fixes 1536×864 virtualization at 125% scaling. | Source builds | Current source | [Engine notes](../engine/README.md#patches) |
| **Deploy guard / group relax** (T-116/T-117) | `ZH_DEPLOY_GUARD_HOLD`, `ZH_DEPLOYED_AVOID`, `ZH_LONG_RANGE_VISION`, and `ZH_GROUP_START_RELAX`; experimental AI fixes, not packaged. | Source builds | Experimental | [Deploy/guard design](research/2026-11-22-deploy-guard-long-range-vision.md) · [Group failures](research/2026-11-21-last-stand-group-path-failures.md) |
| **Optional LTCG build** (T-052) | Link-time code generation; −3.6% median on the 1,000-unit scene and −13.6% p95 in the 5-cycle stress run. | Source builds | Build option | [EXP-010](experiments/EXP-010-ltcg-build.md) |

### Mod-specific patchers and overlays

| Fix / overlay | What it changes | Target | Delivery | Status |
|---|---|---|---|---|
| **OFS AI side normalization** (T-133/T-134) | Normalizes the base America/China/GLA build lists in `AIData.ini` and the base-structure side assignments in `SecretWeaponGeneral.ini`, `SocomGeneral.ini`, and `FortressGeneral.ini`, so the base AI build lists can build them. | Operation Firestorm Beta 02 only | [OFS patcher](../ofs-patcher/README.md) | Verified live for all three base AIs; user playtest confirmed |


The [OFS compatibility patcher](../ofs-patcher/README.md) is a separate, fingerprint-gated tool.
It generates corrected INIs from the user's own `!OFS_INI.big`, journals install and restore,
and refuses stock, ShockWave, other mods and other OFS versions. It is not merged into the
general patcher; OFS game data and live replays are not redistributed.

### Test-only instrumentation

These are not player-facing patches and are excluded from the general patcher:

- `T-015` frame logger and benchmark harness (`ZH_PERF_LOG`, `ZH_MAP`, `ZH_STRESS`, `ZH_PERF_SPLIT`)
- `T-036` ShockWave nuke/destruction stress (`ZH_NUKEFX`, `ZH_NUKEFX_INTERVAL`)
- `T-047` debris/draw and client-phase diagnostics (`ZH_DEBRIS_LOG`, `ZH_PERF_SPLIT`)
- `T-051` frame attribution (`ZH_ATTR_LOG`, `ZH_ATTR_SAMPLE`)
- `T-110` group route cache probe

See [patch layout](../engine/patches/README.md) and [benchmark tooling](../tools/benchmark-entity-heavy.ps1).

### External optional component

| Component | What it changes | Applies to | Status |
|---|---|---|---|
| [**d3d8to9 v1.16.0**](experiments/EXP-006-d3d8to9-wrapper.md) | Routes native Direct3D 8 to Direct3D 9. On the test laptop it selected the GTX 1650 Ti instead of the Intel UHD: heavy 46.9 → 36.8 ms, draw 12.6 → 4.5 ms, exact reference replay. | Stock · ShockWave | Not installed by the general patcher |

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
