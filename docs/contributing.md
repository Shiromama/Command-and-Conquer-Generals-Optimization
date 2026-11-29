# Repository and contributing

Repository layout, contribution rules, build/verification entry points, development disclosure, and licenses.

## Repository map

| Path | What is there |
|---|---|
| [`engine/patches/`](../engine/patches/README.md) | Cumulative source patch and historical per-task snapshots. Not a stack. |
| [`engine/rejected/`](../engine/rejected/T-035/README.md) | Rejected prototypes kept for the record. |
| [`patcher/`](../patcher/README.md) | General performance patcher and mod overlay; mod-specific patchers are separate (the OFS patcher is available). |
| [`docs/`](INDEX.md) | Evidence, experiments, issues, decisions, and project state. |
| [`tools/`](../tools/) | Benchmarks, staging, patching, and analysis scripts. |
| [`artifacts/`](../artifacts/README.md) | Local, gitignored evidence. Not part of the repository. |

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

- [Engine build instructions](../engine/README.md) and [patch layout](../engine/patches/README.md)
- [Patcher usage and recovery](../patcher/README.md)
- [Documentation index](INDEX.md), [current project state](state.json), and
  [contributor instructions](../AGENTS.md)
- [Licenses and upstream attribution](../LICENSE.md)
- [Full benchmark experiment](experiments/EXP-013-original-vs-optimized.md)

Verify the documentation with `python tools/check_docs.py`.

## Development disclosure

This project was developed with assistance from Codex and OpenCode. The
[`.opencode` session notes](../.opencode/continuity.md) document development decisions,
verification results, and remaining work.

## Licenses

The engine patches are GPLv3-or-later with EA's additional terms; the standalone patcher is
GPLv3 only. See [LICENSE.md](../LICENSE.md) and the upstream
[GeneralsGameCode](https://github.com/TheSuperHackers/GeneralsGameCode) project.
