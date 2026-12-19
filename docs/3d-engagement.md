# Slip Out 1.2.0: 3D board and daily play

Plan and audit for the 1.2.0 pass. Goal: a toy-like 3D board that reads at a glance and feels good to touch, plus a fair reason to come back tomorrow. Game rules, level data and star rules do not change.

## Audit of 1.1.1

| Where | Today (1.1.1) | Change in 1.2.0 |
|---|---|---|
| Board drawing | `SlipView._draw_board` paints the tray and pieces in 2D (`PiecePainter`, `BoardPalette`), animation curves in `BarMotion` | Drawing moves behind a stage interface. `SlipStage2D` keeps the 1.1.1 look as **Simple board**; `SlipStage3D` draws wooden blocks on felt |
| Input | Tap, hold to preview, drag cancel; point to cell by `(p - origin) / cell` | Same code; the stage maps screen points to cells (ray onto the board plane in 3D) |
| Screen reader layer | Buttons placed from `PiecePainter.extent/centre` | Placed from `stage.piece_rect(bar)` in both stages |
| Motion | Slide with anticipation and stretch, bump lunge and spring, blocker shake, spin overshoot, pop-in, blink, heart crack, row pulse, heal glow, loss dim, win skip | Same timings drive the 3D pieces; slide ends with a tip over the frame and a drop; bump squashes both pieces and shakes the camera a little; heart breaks into bits; board clear gets a short hit stop, sparkles and a felt ripple |
| Effects time | Real delta | `EffectsClock` for hit stop and shake, never `Engine.time_scale` |
| Sound and haptics | Synth recipes, pentatonic slide notes, 4 haptic patterns with fixed length | Named patterns with amplitude (tick, select, thud, success, error), ±3% pitch on repeats, music ducked during the win |
| Home | Continue, Daily tray with streak, Levels, star total; 2D logo | Continue, Daily tray with streak and freezes, Today's goals, Levels, Looks, Trophies; small 3D logo of blocks sliding off a tray |
| First launch | Opens on home | Opens straight into level 1; home extras appear after the first win |
| Daily | One board per local date, one result, streak resets after a missed day, Copy result | Same board and seed. Streak gets two freezes and keeps best streak and days played. Last 7 dailies playable as practice |
| Results sheet | Stars, bumps and hints, Next, Retry, Replay, Levels | Adds personal best (fewest taps, clean clear), "New best", goal progress, first-win "what's new" lines |
| Settings | Sound, volumes, vibration, theme, text size, reduce motion, patterns, left-handed, tips, reset | Adds Graphics (Auto, High, Balanced, Saver, Simple board) and Shake (Off, Low, Full); debug builds get a perf overlay |
| Saves | `user://save.json`, defaults merged on load | New keys with defaults; 1.1.x saves load with nothing lost |

## Plan

1. Stage split: `view/slip_stage.gd` (interface), `view/slip_stage_2d.gd` (1.1.1 drawing, unchanged look). Animation timers stay in `SlipView`, so switching stages keeps the game state.
2. 3D board: `view/mesh_kit.gd` (rounded box, chamfered cylinder, chevron, marks, blob shadow), `view/slip_stage_3d.gd` (SubViewport, orthographic camera at 60 degrees, one warm sun, MultiMesh per part so a 10x12 board stays well under 70 nodes), `view/look.gd` for the wood, felt and frame looks. Graphics setting with Simple board.
3. Feel: `kit/effects_clock.gd`, 3D particles, tip-over drop, camera shake, idle breathing, haptic patterns, Shake setting.
4. Daily play: `rules/slip_streak.gd`, `rules/slip_goals.gd`, `rules/slip_looks.gd`, `rules/slip_stats.gd`, `rules/slip_achievements.gd`, `rules/slip_best.gd`; home order, past dailies, results sheet, first launch, stuck relief using the existing hint button.
5. Performance: `kit/quality_watch.gd`, quality levels, `tools/perf.gd`, debug overlay, 30 fps on menus.
6. Finish: accessibility on new screens, screenshots in `docs/screens/3d/`, release notes, handoff, version 1.2.0.

## Slip Out choices

- Pitch 60 degrees, piece height 0.3 of a cell: a piece never hides the one behind it (tested).
- Piece colours stay the direction colours from 1.1.0 in every look; a look changes wood grain, frame and felt only.
- Colour-blind patterns become raised marks on the top face (dash up, dot right, ring down, cross left).
- No new currencies, no energy, no notifications, no login rewards, no random unlocks.
