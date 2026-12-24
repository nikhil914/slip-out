# Slip Out

Arrow path-clearing puzzle. A tight grid of arrow bars. Tap a bar and it slides off the board the way its arrow points, as long as nothing is in the way. Tapping a blocked bar bumps and costs a heart.

Offline, no ads, no data collection. Android only, portrait. Package `com.redbrickdev.slipout`.

Current version: 1.4.0 (150 levels, endless tray, daily calendar, daily goals, streak freezes, board looks and trophies).

## Download

Version 1.0.0: [slip-out-1.0.0.apk](https://github.com/nikhil914/rolling-towers/releases/download/apps-v1.0.0/slip-out-1.0.0.apk), released from the rolling-towers repository before the game moved here. Later versions are on this repository's [releases page](https://github.com/nikhil914/slip-out/releases).

## Development

Godot 4.6.3 stable, GDScript with static typing, Compatibility renderer, GUT 9.6.1 for tests. Put `godot` on `PATH` or set `GODOT=/path/to/godot`.

```sh
tools/test.sh               # GUT suite plus a 600-frame headless boot; fails on any error or warning
tools/build_apk.sh          # unsigned release APK in build/
tools/build_release.sh      # signed Google Play bundle in build/, needs the upload key (see docs/store/README.md)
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

For Google Play, follow [docs/store/README.md](docs/store/README.md). Privacy policy: https://nikhil914.github.io/slip-out/privacy/

1. Bump `config/version` in `project.godot` and `version/code` in both presets of `export_presets.cfg` (1.2.1 is 10201; a unit test checks it).
2. Add `docs/release-notes/vX.Y.Z.md`.
3. Publish a GitHub release tagged `vX.Y.Z`, or run the **Release** workflow by hand with that tag.

The workflow signs with the repository secrets `RELEASE_KEYSTORE_BASE64`, `RELEASE_KEYSTORE_PASSWORD`, `RELEASE_KEY_ALIAS` and `RELEASE_KEY_PASSWORD`. Use the same key as the 1.2.1 release so installed copies update. Version 1.0.0 had a different key, so it has to be uninstalled first. A release build also adds the Play bundle (`.aab`). It stops if a secret is missing or wrong, and says which one. `build: signed-check` signs and checks the bundle and publishes nothing. `build: check` does the same with a throwaway key.

The full handoff report, with the rules as built and the project rules, is in [docs/handoff.md](docs/handoff.md).

## History

Split out of [`apps/slip_out`](https://github.com/nikhil914/rolling-towers/tree/main/apps/slip_out) in nikhil914/rolling-towers on 2026-12-17, with its commit history.

## Third-party licences

| Path | Source | Licence |
|---|---|---|
| `addons/gut` | [GUT 9.6.1](https://github.com/bitwes/Gut) | MIT, see `addons/gut/LICENSE.md` |
| `kit/Fredoka.ttf` | [Fredoka](https://github.com/google/fonts/tree/main/ofl/fredoka) by The Fredoka Project Authors | SIL Open Font License 1.1, see `kit/Fredoka-OFL.txt` |
