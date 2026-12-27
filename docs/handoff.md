# Slip Out: handoff

Everything needed to pick up Slip Out as its own project, without reading the rest of the repository first.

## At a glance

| | |
|---|---|
| Game | Slip Out |
| Type | Standalone Android app, portrait |
| Package | `com.redbrickdev.slipout` |
| Version | 1.4.0 (version code 10400) |
| Engine | Godot 4.6.3 stable, GDScript, Compatibility renderer |
| Tests | GUT 9.6.1, kept in `addons/gut` |
| Code | [nikhil914/slip-out](https://github.com/nikhil914/slip-out), split out of [`apps/slip_out/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/slip_out) in [nikhil914/rolling-towers](https://github.com/nikhil914/rolling-towers) with its history |
| Latest release | [apps-v1.0.0](https://github.com/nikhil914/rolling-towers/releases/tag/apps-v1.0.0), APK: [slip-out-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/slip-out-1.0.0.apk) |
| All releases | New releases: https://github.com/nikhil914/slip-out/releases. Version 1.0.0 stays on https://github.com/nikhil914/rolling-towers/releases |
| Status | Released 2026-12-12 as a signed sideload APK. Not on Play yet: store text, graphics, form answers and the checklist are in [docs/store/](store/README.md). |

## What the game is

Arrow path-clearing puzzle. A tight grid of arrow bars. Tap a bar and it slides off the board the way its arrow points, as long as nothing is in the way. Tapping a blocked bar bumps and costs a heart.

### Rules as built

- Grid W x H. A bar has a head cell, a direction and a length of 1 to 3 cells trailing behind the head.
- A bar can leave when every cell from its head to the edge, in its direction, is empty.
- A blocked tap costs one heart (3 per level). Zero hearts loses. Empty board wins. Stars = hearts left.
- Boosters per level: Hint (flashes one free bar) and Undo bump (returns one heart once).
- Generator: bars are added one at a time, each only where its exit path is already clear, so removing them in reverse order always solves the board. Seeded per level with fill ratio, size and length weights from the level data.
- Twist: spin tiles rotate 90 degrees clockwise on tap and leave on the tap after they point at a clear path.

### Content

150 levels in 25 worlds, from 5x5 to 10x12, with spin tiles. 23 are marked hard. Endless boards and daily trays come from the same generator.

Full design brief: [docs/new-games/build-prompt.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/build-prompt.md) (section "Game 2"). Market reasoning: [docs/new-games/trend-research.md](https://github.com/nikhil914/rolling-towers/blob/main/docs/new-games/trend-research.md).

## Where everything is

All paths are relative to the repository root.

| Path | What |
|---|---|
| `project.godot` | Project settings: 1080x1920 portrait, `canvas_items` stretch, `expand` aspect, autoloads `Save` and `Sfx` |
| `export_presets.cfg` | Two presets: `Android` (sideload APK, no Gradle build) and `Android Play` (Gradle, AAB, target SDK 36, signed). Package `com.redbrickdev.slipout`, arm64-v8a and armeabi-v7a, app data backup off. Exports exclude `tests/*`, `tools/*`, `addons/*` |
| `main.tscn`, `main.gd` | Entry scene. `main.gd` extends `Shell` (`kit/shell.gd`) and plugs in the title, levels and game view |
| `rules/` | Game rules, no Node dependencies: `slip_bar.gd` (SlipBar), `slip_board.gd` (SlipBoard), `slip_generator.gd` (SlipGenerator), `slip_level.gd` (SlipLevel), `slip_level_set.gd` (SlipLevelSet) |
| `view/` | Thin views that draw rules state and forward input: `slip_view.gd` (play screen), `slip_stage.gd` with `slip_stage_2d.gd` (Simple board) and `slip_stage_3d.gd` (3D board), `mesh_kit.gd`, `mm_batch.gd`, `look_palette.gd`, `look_swatch.gd`, `hero_3d.gd` (home logo) |
| `data/` | Balance: `levels.tres` (SlipLevelSet, written by `tools/make_levels.gd`) |
| `tools/` | `make_levels.gd` regenerates the balance data. Run with `godot --headless --path . -s res://tools/make_levels.gd`. The tuning tables live at the top of that script. `test.sh`, `build_apk.sh` and `shot.sh` (+ `shot.gd`) run the tests, export the APK and take screenshots |
| `tests/unit/` | GUT tests: `test_slip_board.gd` (9 tests), `test_slip_generator.gd` (4 tests, includes a greedy solve over many seeds) |
| `kit/` | Shell shared with the other small games, first copied from [`apps/_kit/`](https://github.com/nikhil914/rolling-towers/tree/main/apps/_kit) in rolling-towers and now kept here: `save.gd` (JSON save in `user://save.json`), `sfx.gd` (synthesised tones and haptics), `shell.gd` (title, level grid, settings, results, Android back), `ui.gd`, `star_row.gd`, Fredoka font and its OFL licence |
| `art/` | Pictures used by the game and the store: `trophy-*.png` in the trophies list, `result-*.png` on the end-of-board sheets, `icon-block.png` and `feature-tray.png` as sources for `tools/store_art.tscn` (left out of exports) |
| `icon/` | `icon_192.png`, adaptive `foreground.png`, `background.png` and `monochrome.png` (432x432) |

Also in this repository:

| Path | What |
|---|---|
| `addons/gut/` | GUT 9.6.1 test framework (MIT, see `addons/gut/LICENSE.md`). Exports skip it |
| `.github/workflows/release.yml` | Builds, signs and publishes the APK for a `v*` release tag |
| `docs/release-notes/` | Notes for each release tag, used as the release body |

## Build, test, release

From the repository root, with `godot` 4.6.3 on `PATH` (or `GODOT=/path/to/godot`):

```sh
tools/test.sh                # GUT suite + 600-frame headless boot, fails on any ERROR or WARNING
tools/build_apk.sh           # unsigned release APK at build/slip_out-unsigned.apk
tools/build_apk.sh debug     # debug export (needs GODOT_ANDROID_KEYSTORE_DEBUG_* set)
tools/shot.sh out.png 1      # screenshot of level 1 under xvfb; taps are window coords (540x960)
```

`build_apk.sh` needs the Godot 4.6.3 Android export templates and `ANDROID_HOME` pointing at an SDK with build-tools (only `zipalign` and `apksigner` are used, for signing afterwards).

Release (signed APK on GitHub):

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg`. The code follows the name: 1.2.1 is 10201.
2. Add notes at `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release with tag `vX.Y.Z`, or run the **Release** workflow by hand with that tag ([Actions](https://github.com/nikhil914/slip-out/actions/workflows/release.yml)). `build: release` signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS`, `RELEASE_KEY_PASSWORD`; it also adds the Play bundle (`.aab`). `build: debug` makes `com.redbrickdev.slipout.debug` that installs next to the release app. `build: check` tests the bundle build with a throwaway key and publishes nothing.
4. A `release` build stops if one of the four secrets is missing or wrong, and says which one. `build: signed-check` signs and checks the bundle and publishes nothing.

Keep the package name and the signing key. The key changed once, in 1.2.1, so a 1.0.0 install can't update and has to be uninstalled first. Android only installs an update over an app signed with the same key, and Play never allows a package name change.

## Project rules carried over

- Rules in `RefCounted` or `Resource` classes, no Nodes, testable headless. Views stay thin.
- All tuning numbers in `.tres`; regenerate with the `tools/` script rather than hand-editing.
- Seeded `RandomNumberGenerator` and fixed steps, so a level or run replays from its seed.
- Touch first: hit targets at least 48 dp (about 120 px at 1080 wide); mouse emulation on for desktop.
- Board art is made in code: 2D shapes in `_draw()`, 3D meshes from `MeshKit`, no imported models or textures. The icon, store banner, trophies and result sheets use the pictures in `art/`. UI from Containers.
- Offline. No ads, analytics, network or plugins without asking the owner.
- Never use names, art, levels or audio of existing games.
- Git author `Nik <nikhilranjan914@gmail.com>`, Conventional Commit messages, no tool or assistant attribution anywhere.
- Never create, read or commit keystores or passwords.

## 1.2.0: 3D board and daily play

Plan and audit: [docs/3d-engagement.md](3d-engagement.md). Screenshots before and after: `docs/screens/3d/`.

- **Board drawing** goes through `SlipStage`. `SlipView` keeps the board, input and all animation timers; a stage only draws them and maps points to cells, so switching Graphics keeps the game as it is. `SlipStage3D` uses a SubViewport sized to the board, an orthographic camera at 60 degrees, a warm sun with a cool fill light (High and Balanced), no real-time shadow map, painted shading in the vertex colours, soft contact shadows and one MultiMesh per part (about 22 nodes and 8 materials on any board). Taps and screen reader rects use the same projection maths as the camera.
- **Effects** run on `kit/effects_clock.gd` (hit stop and trauma shake, never `Engine.time_scale`). Reduce motion turns off shake, hit stop, idle motion and confetti.
- **Quality**: `kit/quality.gd` levels and `kit/quality_watch.gd`, which steps Auto down on slow frames and offers Simple board once on Saver.
- **Daily play** (`kit/engage.gd` over pure classes in `rules/`): `slip_streak.gd` (two freezes, refill every 7 days played), `slip_goals.gd` (three goals a day, one swap), `slip_looks.gd` (8 looks, unlocked by stars, a world, goal days or daily days), `slip_stats.gd`, `slip_achievements.gd` (15 trophies), `slip_best.gd` (fewest taps per level, removed in 1.4.0).
- **New settings**: Graphics (`graphics`: 0 Auto, 1 High, 2 Balanced, 3 Saver, 4 Simple board), Screen shake (`shake`: 0 Off, 1 Low, 2 Full). Debug builds: tap the version line in Settings five times for an fps, draw call and primitive overlay.
- **New save keys** (all have defaults, 1.1 saves load unchanged): `graphics`, `graphics_auto`, `simple_offer`, `shake`, `goals`, `goal_sets`, `stats`, `best`, `fails`, `relief`, `look`, `last_open`; `daily` gains `freezes`, `days`, `refill`, `used`.
- **Store art**: `tools/store_art.tscn` builds the launcher icon, store icon and feature graphic from `art/`; `tools/store_shots.tscn` takes the store screenshots.
- **Tools**: `tools/perf.sh` prints draw calls and primitives for three states; add `balanced` or `saver` for the other levels. `tools/screens_polish.sh <dir>` shoots the board screenshot matrix (`SIZE=1080x2400` for a tall phone).

## 1.4.0: more to play

- **Levels**: `tools/make_levels.gd` keeps the seeds of the first 30 levels, so saved stars stay valid, and picks the other 120 from many seeds with `rules/slip_score.gd`. The score is the average share of pieces that can leave; lower is harder. Each new world gets harder over its six levels and ends on a `hard` one. A run takes about four minutes.
- **Endless** (`rules/slip_endless.gd`): run key `E<seed>-<board>-<hearts>`. Opens after 6 cleared levels, a heart comes back every 3 boards, every fifth board is an easy one.
- **Calendar** (`rules/slip_calendar.gd`, `kit/calendar_day.gd`): stars per day for this month and last month. A missed day can be caught up until its month ends. That never changes the streak.
- **Weekend trays** (`rules/slip_daily.gd`): bigger boards and 3 hints. `SlipRun.RECIPE` marks saved runs, so an unfinished weekend tray from an older version starts over instead of replaying on another board.
- **No-bump run** (`flow` and `best_flow` in `stats`): pieces slid in a row without a bump, across boards.
- **Extra heart**: after two losses on a level, until it is cleared.
- **New setting**: Tap twice to slide (`tap_twice`).
- **New save keys** (all have defaults, 1.3 saves load unchanged): `endless`, `tap_twice`; `daily` gains `caught` and `months`; `stats` gains `flow` and `best_flow`. `best` is no longer used.

## Open ideas

- New tile types (one-way gates, linked bars).
- Art pass for bars and the bump effect.

## Starter brief for a new project

Paste this as the first message or the project instructions of a new project for this game:

> You are working on **Slip Out**, a small offline Android game in Godot 4.6.3 (GDScript, static typing, Compatibility renderer, portrait 1080x1920), package `com.redbrickdev.slipout`, current version 1.4.0. The code is at https://github.com/nikhil914/slip-out. Read `docs/handoff.md` first. Rules live in `rules/` with no Node dependencies, views in `view/`, balance in `data/*.tres`, GUT tests in `tests/unit/`. Run `tools/test.sh` before every commit; it must pass with no errors or warnings. Follow the project rules in that file.
