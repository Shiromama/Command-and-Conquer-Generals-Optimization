# Benchmarks

The 1,000-unit Last Stand evidence, GPU/visual trades, fixture attribution, and full limitations.

<a id="performance-findings"></a>
<a id="above-30-fps-in-the-1000-unit-last-stand-window"></a>

## Evidence: the Last Stand benchmark

[VERIFIED] A 481-frame heavy window (frames 16,919–17,399 of a 17,402-frame replay, 1,000 units,
1920×1080) runs at **30.1 ms / 33.3 FPS** with the opt-in 66% ally-congestion price, and
**29.0 ms / 34.5 FPS** when the three visual trades are added. The same build measured
**36.8 ms / 27.2 FPS** with full visuals on the GTX 1650 Ti, and **46.9 ms / 21.3 FPS** on the
native Direct3D 8 / Intel path in the matched A/B pair.

![Last Stand heavy-window frame time by configuration](assets/last-stand-heavy-window.svg)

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
[Full result and limitations](research/2026-11-25-last-stand-congestion-price.md) ·
[Hardware](environment.md#5-host-hardware-target-machine)

The **downloadable alpha ships the 33% profile**, not the 66% benchmark row above. At 33% the
benchmark replay resolves around frame 8,400, before the heavy window, so the general patcher
does not claim the 29.0 ms / 34.5 FPS result. The 66% value and the visual trades remain source/playtest
configurations.

### What moved the needle

- **Route the game to the discrete GPU.** [VERIFIED] Native Direct3D 8 exposes only the Intel
  UHD adapter on this hybrid laptop. The optional `d3d8to9` v1.16.0 wrapper routes the same
  build to the GTX 1650 Ti: heavy 46.9 → 36.8 ms, draw 12.6 → 4.5 ms, exact reference replay.
  The wrapper is not installed by the general patcher.
  [GPU path](experiments/EXP-006-d3d8to9-wrapper.md)
- **Charge less for ally congestion.** [VERIFIED] `ZH_ALLY_COST_PCT=66` cuts pathfinding from
  14.7 to 9.7 ms/frame and heavy from 36.8 to 30.1 ms, deterministically. It changes group
  routing and the battle, so it stays an opt-in gameplay trade.
  [Congestion-price note](research/2026-11-25-last-stand-congestion-price.md)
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
[Setup and full results](experiments/EXP-013-original-vs-optimized.md#5-uncapped-re-run-t-058--the-definitive-numbers) ·
[Test hardware](environment.md)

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
diverges in places ([ISSUE-0108](issues/ISSUE-0108-last-stand-replay-sync.md)); mod
compatibility is not certified.
