# UI REDESIGN: IMPLEMENTATION PROMPT (Slip Out, Godot)

Audience: a future coding session. Dense spec. Execute in phases (§17).
Adapted from the Last Footstep redesign prompt (Kotlin/Compose) for this app's stack. Method kept: audit, design system, phased plan, accessibility, feel, screenshots, tests. Stack-specific parts translated to Godot 4.6.3.
Repo state at time of writing: Slip Out 1.0.0, 30 levels, `apps/slip_out/` in nikhil914/rolling-towers.

---

## 0. HARD CONSTRAINTS

- Stack fixed: Godot 4.6.3 stable, GDScript with static types, Compatibility renderer, portrait 1080x1920 canvas, `canvas_items` stretch, `expand` aspect. Android only.
- DO NOT change game rules (`rules/slip_board.gd`, `slip_bar.gd`, `slip_generator.gd`), level data (`data/levels.tres`) or balance (hearts, hints, heals, stars). Existing tests stay green unchanged. Add tests; never weaken existing ones.
- Work only inside `apps/slip_out/`. Do not edit `apps/_kit/`, `apps/tools/`, `addons/` or `.github/`. Change the app's own `kit/` copy.
- `apps/tools/test.sh slip_out` passes with no ERROR or WARNING before every commit.
- Rules stay in RefCounted/Resource classes with no Node dependencies; views stay thin. New logic (progress, daily, run replay, descriptions, motion maths) goes in pure classes with GUT tests.
- No plugins, ads, analytics, network or IAP. No energy, timers or lives beyond the existing per-level hearts.
- Never use names, art, levels or audio of existing games. All art drawn in code (`_draw()`), all sounds synthesised in code. No emoji glyphs for icons.
- Every player-facing string in `kit/strings.gd`.
- Bump `config/version` (project.godot) and `version/code` (export_presets.cfg) once for the redesign PR.

## 1. CURRENT STATE AUDIT (1.0.0)

Files: `main.gd` (Shell hooks), `kit/shell.gd` (title, level grid, settings, results overlay, back), `kit/ui.gd` (dark palette constants, theme), `kit/save.gd`, `kit/sfx.gd` (6 tones), `kit/star_row.gd`, `view/slip_view.gd` (draws board, taps, hint, heal).

| # | Where | Problem | Fix |
|---|---|---|---|
| A1 | All buttons | 132 px tall = 44 dp at 360 dp width; below 48 dp | Tokens: 48 dp = 144 px minimum |
| A2 | `kit/ui.gd`, `slip_view.gd` | Hard-coded colours and sizes; dark only; no text size | Tokens, light and dark palettes, System/Light/Dark, Text size |
| A3 | Title | Rule paragraph is the only teaching; no Continue | Home with Continue card, Daily card; teach by doing (§9) |
| A4 | Level grid | Flat grid, locked = disabled "-" button, no current marker, no worlds, strict one-by-one unlock | Path map in worlds; lock icon; pulsing current node; 3-level anti-stall window (§8) |
| A5 | Board | Bars differ by colour per direction plus one small arrow; flat look; dots for empty cells | Wooden block pieces with grain, chevrons along the length, eyes on the head (§3) |
| A6 | Bump | 0.25 cell nudge; does not show what blocks; heart just disappears | Lunge to the blocker, blocker flashes and shakes, lane flashes, heart cracks (§7) |
| A7 | Hint | Flashes 1.6 s then gone | Glow and pointing hand until the next tap |
| A8 | Heal | "Heal (1)" grey with no reason | Icon button with heart, count badge; disabled text says why |
| A9 | Planning | No way to see a bar's lane before paying a heart | Hold a bar to preview its lane: clear lane green to the edge, blocked lane red up to the blocker (§6) |
| A10 | Spin tiles | Purple circle; rotation instant; never explained | Round puck with curved arrow; animated quarter turn; first-time tip |
| A11 | Results | Centred overlay; win and loss look alike; loss gives no reason; stars static | Bottom sheets: stars pop one by one with rising notes; loss names the cause (§7) |
| A12 | Audio | 6 single tones, no variation, no volume, no music | Layered synth SFX, pentatonic slide notes, volume sliders, calm music loop |
| A13 | Haptics | One length for everything | Named patterns: tick, double tick, thud, success |
| A14 | Effects | No particles or celebration | Pooled particles (max 48, 1.2 s) |
| A15 | Accessibility | Board invisible to screen readers; no keyboard play; no reduce motion; no colour-blind aid | Focusable bar buttons with names, live line, keyboard play, reduce motion, pattern aid (§13) |
| A16 | Progress | Leaving or closing the app loses the level in progress | Run saved after every action, Continue resumes it (§10) |
| A17 | Settings | Only Sound and Vibration; no credits or licences; no reset | Full settings (§12), Credits with Fredoka OFL and Godot MIT |
| A18 | HUD | "18 left" in small muted text in the corner | Progress pill "18 left" with a fill bar |
| A19 | Strings | Scattered through scripts | `kit/strings.gd` |
| A20 | Input | Taps on gaps are ignored; 10-wide boards give 33 dp cells | Tap tolerance: nearest bar within 0.25 cell of its edge; board fills the width |
| A21 | Replay | Nothing after level 30 | Daily puzzle from the existing generator and a streak (§14) |

## 2. DESIGN PILLARS

1. Theme maps to rule: pieces are little wooden blocks on a felt tray, each looking the way it will slide. A blocked block bumps its nose. "Clear the tray" is the goal.
2. Every tap answers within one frame (visual) and 50 ms (sound/haptic). Many small redundant responses to one action.
3. Calm board first; motion only on the moving piece, the blocker and the win.
4. Teach by doing; at most one short line at a time.
5. Progress always visible and always saved.

## 3. PIECE CHARACTER (bars)

- Bar = rounded wooden block (radius 0.28 cell), base colour per direction, darker grain lines along the length, soft drop shadow (0, 0.05 cell).
- Head cell carries two eyes (white ovals, ink pupils) looking along the bar's direction; chevrons on the trailing cells point the same way, so direction reads without colour.
- Spin tile = round puck, curved arrow plus small eyes; never a bar shape.
- States (driven by `BarMotion`, pure maths, tested):

| State | Trigger | Spec |
|---|---|---|
| Idle | none | blink every 2.5-6 s per piece (phase from index), 120 ms; no board-wide motion |
| Anticipate | tap accepted, lane clear | 0-60 ms pull back 0.08 cell, squash along axis 0.9 |
| Slide | | 60-420 ms ease-in out of the tray, stretch 1.08 along axis, fade only after the edge; puff at the edge |
| Bump | tap, lane blocked | lunge to the gap before the blocker (max 0.35 cell), back with a spring; eyes squint; blocker shakes 3 cycles 220 ms with a red outline; lane cells flash |
| Spin | tap on spin tile | quarter turn over 180 ms with overshoot |
| Hint | hint used | warm glow ring + pointing hand, until the next tap |
| Preview | hold 280 ms | lane dots to the edge (clear) or to the blocker (blocked); blocker outlined |
| Win | last piece out | confetti in piece colours (max 40), sheet after 0.6 s |
| Level start | enter | pieces pop in staggered by (x+y)*15 ms, max 400 ms |

Reduce motion: no squash/stretch, no pop-in, no shake (outline only), slides 150 ms, half the particles.

## 4. VISUAL DESIGN SYSTEM

### 4.1 Tokens (`kit/tokens.gd`)
- Units: 1 dp = 3 px on the 1080 px wide canvas (360 dp phone).
- Spacing 4, 8, 12, 16, 24, 32 dp. Radii 8, 16, 24 dp, pill. Touch target 48 dp.
- Type (sp, scaled by Text size 1, 1.15, 1.3): Caption 12, Body 15, Label 14, Title 20, Headline 26, Display 40. Font: Fredoka (OFL, bundled).
- Motion: fast 120 ms, base 220 ms, slow 400 ms.
- Colour roles, light and dark: bg, surface, surface_alt, outline, primary (mint #2fb98a light / #4fd1a5 dark), on_primary, text, text_muted, success, danger, warn, gold, scrim. Text 4.5:1 or more, status colours 3:1 or more, tested.

### 4.2 Worlds (no level data change)
30 levels = 5 worlds of 6. Each world sets the tray felt colour, a low-contrast motif (dots, stitches, stripes, grid, stars) and its accent.

| World | Levels | Felt | Motif | Note |
|---|---|---|---|---|
| 1 Meadow | 1-6 | sage | dots | single-cell and short pieces |
| 2 Harbour | 7-12 | sea blue | stitches | longer pieces |
| 3 Workshop | 13-18 | warm sand | wood stripes | spin tiles arrive (level 13) |
| 4 Dusk | 19-24 | plum | diagonal lines | big trays |
| 5 Night | 25-30 | navy | small stars | finale |

Dark mode: deeper felt tones, pieces stay bright. Direction colours: up sky blue, right amber, down green, left rose; spin violet. Colour-blind aid adds a pattern per direction (stripes, dots, rings, cross-hatch).

## 5. HUD (portrait, top to bottom)
1. Top bar: back icon (48 dp), level title "World 2 · 9", help icon.
2. Hearts row (3 drawn hearts) and progress pill "18 left" with fill.
3. Board: fills the rest; 16 dp side gutters; centred.
4. Bottom bar: Hint (bulb icon + count badge) and Heal (heart-plus + badge), 56 dp round buttons with text under; order swaps with Left-handed.

## 6. INPUT
- Tap: bar under the finger; on a gap, the nearest bar whose edge is within 0.25 cell (wider made gap taps cost hearts). Logic applies at once; animation is presentation only; never block input on animation.
- Hold 280 ms on a bar: lane preview (§3); release without moving cancels the tap. Move more than 0.4 cell cancels.
- Keyboard: arrows/Tab move focus over bars, Enter/Space taps, H hint, E heal, P preview focused bar, Esc back.

## 7. FEEDBACK STATES AND FLOWS
- Bump: as §3; the heart that is lost cracks and falls; when one heart is left the hearts row pulses once and the Heal button glows if a heal is left.
- Win (≤ 2.5 s, tap to skip): last slide, confetti, bottom sheet: title, stars pop one by one (each +1 note, tick), stats ("No bumps", "1 hint"), primary Next, secondary Replay and Map. World complete adds a world badge line.
- Loss: board dims, last blocker stays outlined; sheet "Out of hearts" + cause ("That piece was blocked by the one ahead of it"), primary Retry, secondary Map.
- Stars rule unchanged: stars = hearts left (min 1). Shown on the sheet and in Help.

## 8. LEVEL MAP
- Vertical scroll, world header cards (name, felt swatch, stars x/18), nodes on a dotted path zig-zagging left and right.
- Node states by shape and icon, not colour only: locked (lock), open (number), current (filled, gentle pulse ring; no pulse with reduce motion), cleared (stars under it), perfect (gold rim).
- Unlock: level n+1 opens when n is cleared; up to 3 open uncleared levels at once so a stuck player can move on. Progression only; rules unchanged.
- Map scrolls to the current node on open.
- Home: title, Continue card (level in progress or next open level), Levels, Daily card with streak, Settings.

## 9. ONBOARDING, HELP, HINTS
- Level 1: pointing hand on a free piece: "Tap a piece to slide it out." After the first slide: none.
- First bump ever: "Blocked! That cost a heart." with the blocker outlined.
- First hold-preview tip on level 2: "Hold a piece to see its path."
- First spin tile (level 13): "Round pieces turn when they're stuck."
- First time Heal is usable: "Heal gives a heart back once."
- Tips stored in the save; Settings "Show tips again".
- Help sheet (? button): 3 drawn cards (Tap to slide · Blocked costs a heart · Round pieces turn), stars rule, controls, accessibility features.
- Hints keep the level's own count (balance unchanged).

## 10. PERSISTENCE
- Save stays version 1 JSON; new keys filled with defaults on load: `settings` (sound, music, haptics, reduce_motion, theme, text_scale, aid, left_handed), `tips`, `run` (level key + action list), `last_level`, `daily` (last_date, streak, best, stars per date).
- `SlipRun` (pure): records `tap i`, `hint`, `heal`; `replay(board)` rebuilds the board from the level seed; to_dict/from_dict. Saved after every action; cleared on win or loss.

## 11. SOUND AND HAPTICS
- `kit/sfx.gd`: layered synth recipes made at start-up (sine/triangle/noise): tap, slide (pitched up a major pentatonic scale per consecutive clear, wraps after 2 octaves, resets on bump), bump, spin, hint, heal, star 1-3 (rising), win, lose, unlock, sheet. Same sound never restarts within 50 ms; small pitch variation.
- Music: one calm loop rendered by `tools/make_music.gd` to `data/audio/music.res` (original, reproducible).
- Volumes: Effects, Music; Sound off mutes both. Sound never the only cue.
- Haptics: tick (slide), double tick (bump), thud (loss), success pattern (win), all off with Vibration off.

## 12. SETTINGS
Sound on/off, Effects volume, Music volume, Vibration, Theme (System/Light/Dark), Text size, Reduce motion (default follows the system), Colour-blind patterns, Left-handed buttons, Show tips again, Reset progress (two-step), Credits and licences, version.

## 13. ACCESSIBILITY
- Touch: every control 48 dp or more; board tap tolerance (§6).
- Colour never alone: arrows/chevrons/eyes give direction; pattern aid; locked = lock icon; blocker = outline + shake.
- Motion: reduce motion (§3); no flashing faster than 3 per second.
- Screen readers: one invisible focusable button per piece over the board, name "Right-pointing piece, 2 long, row 3, column 4, path clear" (`SlipDescribe`, tested); activating it taps. A live line announces results ("Slid out. 17 left.", "Blocked by the piece at row 3, column 6. 2 hearts left."). Every icon button has an accessibility name.
- Keyboard: whole game playable (§6); focus ring only after keyboard use.
- Text size up to 1.3x without clipping.

## 14. RETENTION (no dark patterns)
- Daily puzzle: one board per local date from the existing generator, seed = yyyymmdd, size and fill from a fixed mid-range table (not the level data). Streak (+1 per day cleared, reset on a missed day), best streak, share line copied to the clipboard ("Slip Out daily 2026-12-17: 3 stars").
- Do not add energy, timers, ads, notifications.

## 15. COPY
Short, warm. "18 left" · "Clear!" · "Blocked! That cost a heart." · "Out of hearts" · "Hold a piece to see its path."

## 16. FILE PLAN (inside apps/slip_out/)
```
kit/      tokens.gd, ui.gd (theme from tokens), strings.gd, icons.gd, sheet.gd, particle_pool.gd,
          sfx.gd, save.gd, shell.gd (home, map, settings, help, credits, sheets), star_row.gd
rules/    unchanged + slip_progress.gd, slip_run.gd, slip_daily.gd, slip_describe.gd, slip_worlds.gd
view/     slip_view.gd (board, input, HUD), bar_motion.gd (pure), board_palette.gd
tools/    make_levels.gd (unchanged), make_music.gd, screenshots.gd
tests/unit/ existing + test_tokens, test_progress, test_run, test_daily, test_describe, test_bar_motion, test_sfx
docs/     this file, ui-redesign.md (audit status + phase log), screens/*.png
```

## 17. PHASES (one PR, one commit or more per phase; version 1.1.0)
| Phase | Scope | Acceptance |
|---|---|---|
| P1 Foundation | tokens, theme, strings, save keys, map + unlock window, settings, home | tokens contrast test; progress tests; save round-trip |
| P2 Board | tray, worlds, piece look, faces, chevrons, HUD | screenshots of each world light/dark |
| P3 Motion + input | BarMotion, slide/bump/spin/hint/preview, tap tolerance | BarMotion tests; hold preview works on phone |
| P4 Feel | SFX, music, haptics, particles, win/loss/quit sheets | mute and volumes work; reduce motion verified |
| P5 Teach + a11y | tips, help, describe, access layer, keyboard, aid, left-handed | TalkBack can clear level 1 with the access buttons; keyboard clears level 1 |
| P6 Retention | daily, streak, share, resume run | daily deterministic per date (test); run replay equals live board (test) |

Per PR: screenshots in `docs/screens/`, phone checklist, no change to rules or `levels.tres`.

## 18. OPEN RESEARCH
1. Real TalkBack behaviour of Godot 4.6 accessibility on Android devices.
2. Following the phone's silent switch needs a plugin (needs owner approval).
3. Playtest whether 3 hearts on 10x12 boards is a wall once hold-preview exists.
4. Store screenshots and a privacy policy page before any Play release.
