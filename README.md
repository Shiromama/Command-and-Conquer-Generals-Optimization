# Zero Hour Engine Optimization

**Source-level engine patches and reversible singleplayer installers for Command & Conquer:
Generals Zero Hour.**

EA has not endorsed and does not support this product.

The project rebuilt the Zero Hour engine from EA's released source (via
[TheSuperHackers/GeneralsGameCode](https://github.com/TheSuperHackers/GeneralsGameCode)) and
delivers a reversible Windows singleplayer alpha patcher. It covers pathfinding and group
movement, the rendering/GPU path, correctness and compatibility fixes, and a documented evidence
trail. The current general patcher is a singleplayer alpha; multiplayer, replays, existing saves,
and untested mods remain uncertified.

**Quick links:** [Patchers](#patchers) · [Install](#install) · [Benchmarks](docs/benchmarks.md) · [Patch catalog](docs/patch-catalog.md)

## Patchers

| Patcher | Target | Download |
|---|---|---|
| **General performance patcher** (`v0.1.0-alpha.2`) | Stock Zero Hour 1.04 and ShockWave 1.201 | [ZIP (21.6 MB)](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/download/v0.1.0-alpha.2/zh-patcher-0.1.0-alpha.2.zip) · [Release notes](https://github.com/Shiromama/Command-and-Conquer-Generals-Optimization/releases/tag/v0.1.0-alpha.2) |
| **OFS compatibility patcher** | Operation Firestorm Beta 02 only | [Source and usage](ofs-patcher/README.md) |
| **Source / custom build** | Developers and testers | [Engine build](engine/README.md) · [Patcher guide](patcher/README.md) |

The general patcher is a singleplayer alpha: Windows, unsigned, system Direct3D 8. It ships the
**33% ally-cost profile**, not the 66% benchmark, and does not install `d3d8to9`. Variants and
limits are in [Compatibility](docs/compatibility.md). The OFS patcher is a separate data-only tool
and is not part of the general patcher.

<a id="quick-start"></a>

## Install

1. Close Zero Hour and any mod launcher. Make a writable copy of your compatible Zero Hour
   installation.
2. Download the general patcher ZIP from [Patchers](#patchers), extract it into a separate folder,
   open `Patcher.cmd`, select your game copy, and choose **Install**.
3. Open `Generals.exe` from the patched copy and start a singleplayer skirmish.
4. To restore the original files, close the game, open `Patcher.cmd`, select the same copy, and
   choose **Uninstall**.

## Compatibility at a glance

| Game variant | Support |
|---|---|
| Stock Zero Hour 1.04 | Alpha.2 general patcher; verified singleplayer startup |
| ShockWave 1.201 | Alpha.2 general patcher; verified singleplayer startup |
| Operation Firestorm Beta 02 | Alpha.2 engine plus the separate OFS compatibility patcher |
| Other data-only mods | May load; untested |
| Multiplayer, replays, old saves | Not supported |

**Verified (SP)** means install, restore, and singleplayer startup were verified on that variant;
it is not a gameplay, multiplayer, or replay certification.
[Full compatibility and variant notes](docs/compatibility.md)

## Operation Firestorm Beta 02

OFS Beta 02 reassigns the base-faction structure sides, which stalls the base AIs. The separate
OFS compatibility patcher in [Patchers](#patchers) generates corrected loose INIs from the user's
own `!OFS_INI.big`, journals install and restore, and refuses other versions. All three base AIs
were verified live; the user playtest confirmed the fix. It is not part of the general patcher,
and no OFS game data or replays are redistributed.

<a id="performance-findings"></a>
<a id="above-30-fps-in-the-1000-unit-last-stand-window"></a>
<a id="why-shockwave-and-last-stand"></a>
<a id="delivery-channels"></a>
<a id="patch-catalog"></a>

## Documentation

- [Benchmarks](docs/benchmarks.md) — the 1,000-unit Last Stand results, GPU/visual trades, and
  fixture attribution.
- [Patch catalog](docs/patch-catalog.md) — every general, source-only, mod-specific, test-only,
  external, and rejected patch with its evidence.
- [Compatibility](docs/compatibility.md) — variant notes, delivery channels, and exact patcher
  scope.
- [Repository and contributing](docs/contributing.md) — repository map, contribution rules,
  build/verification entry points, development disclosure, and licenses.
- [Research](docs/research/), [experiments](docs/experiments/), [issues](docs/issues/),
  [decisions](docs/decisions/), [project state](docs/state.json), and
  [session notes](.opencode/continuity.md).

<a id="repository-map"></a>
<a id="contributing-a-patch"></a>
<a id="source-build-and-verification"></a>
<a id="development-disclosure"></a>
<a id="licenses"></a>

## Limitations

- Singleplayer alpha only: no multiplayer, replays, or existing saves.
- Stock 1.04 and ShockWave 1.201 are the tested variants; other mods are untested.
- The OFS patcher is exact-fingerprint only for Operation Firestorm Beta 02.
- Unsigned; test on a disposable copy.
- No game, mod, map, replay, or extracted game assets are redistributed.

## Credits and licenses

Command & Conquer, Generals, Zero Hour, ShockWave, Operation Firestorm, and the Last Stand map are
the property of their respective owners. This is an unofficial fan project and is not affiliated
with or endorsed by EA, SWR Productions, the Operation Firestorm authors, or the map author.
Credits and the full benchmark disclaimer are in [Benchmarks](docs/benchmarks.md).

This project was developed with assistance from Codex and OpenCode. The
[`.opencode` session notes](.opencode/continuity.md) document development decisions, verification
results, and remaining work. The engine patches are GPLv3-or-later with EA's additional terms; the
standalone patcher is GPLv3 only. See [LICENSE.md](LICENSE.md) and
[ENGINE-LICENSE.md](ENGINE-LICENSE.md), plus the upstream
[GeneralsGameCode](https://github.com/TheSuperHackers/GeneralsGameCode) project.
