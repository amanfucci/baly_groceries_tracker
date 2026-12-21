# State

Verified repository snapshot on 2026-12-03. The feature tip identifies the source immediately before this documentation commit. Use Git to resolve the current tip.

- This candidate combines the two feature branches with the former default branch as source version `1.2.0+207`. The branch below identifies the pre-merge feature baseline.
- Verified feature tip is `454d7c3c1eff449d4d8697f2b906a4a553c1ec90`.
- Implementation for this branch. Combined location/depletion, scheduled backup, nutrition profiles, Nutrients and Macros tabs, and manual/automatic JSON exports with legacy SQLite restore. Schema v4.

## Branch inventory and evidence

| Branch | Verified feature tip | Evidence |
| --- | --- | --- |
| `main` | `e63272d29f91c1d7d3ca01720e5a032db670bdf1` | Source and schema inspected. No new runtime verification attributed to main. |
| `feature/location-depletion` | `21695add50496d7673612770df2d634d9c53cbc8` | [Successful debug build](https://github.com/amanfucci/baly_groceries_tracker/actions/runs/46249385876) |
| `feature/automatic-daily-backup` | `454d7c3c1eff449d4d8697f2b906a4a553c1ec90` | [Successful debug build, analysis and 14 tests](https://github.com/amanfucci/baly_groceries_tracker/actions/runs/46871267641) · [Successful release-mode build](https://github.com/amanfucci/baly_groceries_tracker/actions/runs/46871267702) |

## Completed and checked

- `533e27f` added daily backups, `f067492` merged the location changes, and `454d7c3` added nutrition and JSON interchange. The merge's debug workflow also passed. [Merge build](https://github.com/amanfucci/baly_groceries_tracker/actions/runs/46600726703)
- Prior workspace checks exercised older SQLite snapshots, nutrition estimates and navigation, JSON round trips and restore using desktop SQLite plus a mocked picker, and mixed-format rotation using a simulated Android document provider. These are historical local reports, with no claimed hardware test.
- The English and Arabic READMEs identify the tagged fork source separately from the upstream app downloads. Earlier handoff notes mention unpublished screenshots. This release candidate uses tracked assets.
- The local APK build had previously hit workspace disk limits. GitHub Actions subsequently produced APKs. Physical-device behavior and distribution prerequisites remain open in [TASKS.md](TASKS.md).

## ShelfTally rebrand

The rebrand branch is based on the earlier v1.2.0 source release
(`304d46e68f0f3983fff1fdab71bfe785307faaf0`). Its distinct app ID is
`io.github.amanfucci.shelftally`. It replaces upstream-branded distribution
graphics and removes old store screenshots from the current product material.
Cross-app migration uses manual export and restore.
