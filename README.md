# Slip Out

Arrow path-clearing puzzle. A tight grid of arrow bars. Tap a bar and it slides off the board the way its arrow points, as long as nothing is in the way. Tapping a blocked bar bumps and costs a heart.

Offline, no ads, no data collection. Android only, portrait. Package `com.redbrickdev.slipout`.

Current version: 1.2.0 (3D wooden board, daily goals, streak freezes, board looks and trophies).

## Download

Version 1.0.0: [slip-out-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/slip-out-1.0.0.apk), released from the rolling-towers repository before the game moved here. Later versions are on this repository's [releases page](https://github.com/nikhil914/slip-out/releases).

## Development

Godot 4.6.3 stable, GDScript with static typing, Compatibility renderer, GUT 9.6.1 for tests. Put `godot` on `PATH` or set `GODOT=/path/to/godot`.

```sh
tools/test.sh               # GUT suite plus a 600-frame headless boot; fails on any error or warning
tools/build_apk.sh          # unsigned release APK in build/
tools/shot.sh out.png 1     # screenshot of level 1 under xvfb
tools/perf.sh               # draw calls and primitives of the 3D board in three states
godot --headless --path . -s res://tools/make_levels.gd   # regenerate the balance data in data/
```

| Folder | What |
|---|---|
| `rules/` | Game rules as RefCounted and Resource classes, no Nodes, tested headless |
| `view/` | Thin Control views that draw rules state and forward input |
| `data/` | Balance `.tres` files, written by `tools/make_levels.gd` |
| `tests/unit/` | GUT tests |
| `kit/` | Shell: title, level grid, settings, results, save, sound, UI helpers |
| `icon/` | Launcher icons |
| `tools/` | Data generator and the test, build and screenshot scripts |
| `addons/gut/` | GUT, excluded from exports |

## Release

1. Bump `config/version` in `project.godot` and `version/code` in `export_presets.cfg`.
2. Add `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release tagged `vX.Y.Z`, or run the **Release** workflow by hand with that tag.

The workflow signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`. Use the same key as the 1.0.0 release so installed copies update. Without the secrets it builds a debug APK instead.

The full handoff report, with the rules as built and the project rules, is in [docs/handoff.md](docs/handoff.md).

## History

Split out of [`apps/slip_out`](https://github.com/nikhil914/rolling-towers/tree/main/apps/slip_out) in nikhil914/rolling-towers on 2026-12-17, with its commit history.

## Third-party licences

| Path | Source | Licence |
|---|---|---|
| `addons/gut` | [GUT 9.6.1](https://github.com/bitwes/Gut) | MIT, see `addons/gut/LICENSE.md` |
| `kit/Fredoka.ttf` | [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) by The Fredoka Project Authors | SIL Open Font License 1.1, see `kit/Fredoka-OFL.txt` |
