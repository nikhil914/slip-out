# Slip Out UI redesign (1.1.0)

Built from `docs/ui-redesign-prompt.md`. Rules, level data and balance are unchanged:
`rules/slip_bar.gd`, `slip_board.gd`, `slip_generator.gd`, `slip_level*.gd` and
`data/levels.tres` are untouched, and the original board and generator tests pass as they were.

## Audit status

| # | Status | What changed |
|---|---|---|
| A1 | Done | 48 dp (144 px) minimum on every control; tool buttons 56 dp tall |
| A2 | Done | `kit/tokens.gd`; light and dark palettes; Theme System/Light/Dark; Text size 1.0/1.15/1.3 |
| A3 | Done | Home with Continue and Daily cards; level 1 teaches with a pointing hand |
| A4 | Done | Path map in 5 worlds of 6, lock icons, pulsing current node, 3-level unlock window |
| A5 | Done | Tray with felt and per-world motif; pieces with rim, shine, grain, chevrons, eyes and nose |
| A6 | Done | Lunge, blocker shakes with red outline, lane flashes, heart shakes and greys out |
| A7 | Done | Hint glows gold with a pointing hand until the next tap |
| A8 | Done | Hint and Heal icon buttons with count badges; a tip says why when unusable |
| A9 | Done | Hold 280 ms: green dots to the edge, or a red cross and outline on the blocker |
| A10 | Done | Round puck with curved arrow; animated quarter turn; first-time tip |
| A11 | Done | Bottom sheets; stars pop with rising notes; loss names the cause |
| A12 | Done | 12 synth sounds, pentatonic slide notes that reset on a bump, volumes, 12 s music loop |
| A13 | Done | tick, double, thud, success |
| A14 | Done | Pooled particles (48 max): edge puff per slide, confetti on clear |
| A15 | Done | One focusable button per piece with a spoken name, live line, keyboard play, reduce motion, patterns |
| A16 | Done | Run saved after every action and resumed from Continue |
| A17 | Done | Full settings, credits with the Godot MIT and Fredoka OFL texts, two-step reset |
| A18 | Done | "18 left" pill with a fill bar |
| A19 | Done | `kit/strings.gd` |
| A20 | Done | Board fills the width; gap taps pick a piece within 0.25 cell of its edge |
| A21 | Done | Daily tray from the generator, streak, best streak, copy result |

The three extras left out of 1.1.0 came in 1.1.1: the hearts row pulses once and Heal glows
while one heart is left and a heal is spare; a tap (or Enter, Space, Esc) during the win
skips to the results sheet, and a tap on the sheet shows every star at once; on a loss the
board dims and the piece that blocked the last move stays outlined.

## Phase log

- P1 Foundation: tokens, theme, strings, save keys (`tips`, `run`, `last_level`, `daily`, new
  settings), map with worlds and the unlock window, settings, home. Tests: `test_tokens`,
  `test_slip_progress`.
- P2 Board: `view/board_palette.gd`, `view/piece_painter.gd`, HUD.
- P3 Motion and input: `view/bar_motion.gd` (pure, tested in `test_bar_motion`), hold preview,
  tap tolerance (`SlipDescribe.nearest`, tested).
- P4 Feel: `kit/sfx.gd` recipes, `tools/make_music.gd` → `data/audio/music.res`, haptics,
  particles, win, loss and quit sheets. Test: `test_sfx`.
- P5 Teach and accessibility: tips, help sheet with drawn cards, `SlipDescribe` names, access
  layer, H/E/P keys, colour-blind patterns, left-handed order. Tests: `test_slip_describe`,
  `test_shell`.
- P6 Retention: `SlipDaily`, streak, share line, `SlipRun` resume. Tests: `test_slip_daily`
  (a year of dailies is solvable), `test_slip_run` (replay equals the live board).
- P7 Extras (1.1.1): `BarMotion.row_pulse`, `glow` and `dim`; `SlipView.skip_win`,
  `heal_glows` and `lost_blocker`; `StarRow.skip`; `Sheet.tapped`. Tests in `test_bar_motion`
  and `test_shell`.

Screenshots: run `tools/screenshots.tscn` (see the header of `tools/screenshots.gd`); they go
to `docs/screens/`.

## Phone checks still needed

Hold preview feel, TalkBack on the piece buttons, haptics strength, music level against the
effects, text size 1.3x on a small phone, and whether "Reduce motion: System" reads the phone
setting (on the Linux machine used for screenshots it reported on). For 1.1.1: whether the
Heal glow reads clearly at one heart, and whether tapping to skip the win feels right.
