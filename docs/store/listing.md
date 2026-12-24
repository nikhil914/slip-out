# Store listing text

Paste these into Play Console > Grow users > Store presence > Main store listing. The text describes 1.4.0. When you upload an older bundle, use this file from that version's tag.

## App name (max 30)

Slip Out: Arrow Block Puzzle

(The launcher label on the phone stays "Slip Out".)

## Short description (max 80)

Slide wooden blocks off the tray in the right order. Offline, no ads.

## Full description (max 4000)

Clear the tray, one piece at a time.

Every wooden block looks the way it wants to go. Tap one and it slides off the tray, as long as nothing is in its path. Tap a blocked one and it bumps, and that costs a heart. Find the order that lets every piece out.

HOW IT PLAYS
- Tap a piece to slide it out the way its arrow points.
- Hold a piece to check its path first. Looking is free.
- Round pieces turn when they are stuck. Turn them until the way is clear.
- You have three hearts per level. The hearts you keep become your stars.
- Stuck? A hint shows a piece that can go, and Heal gives one heart back.

WHAT'S INSIDE
- 150 levels in 25 worlds, from small trays to a packed 10 by 12 board. Every level can be solved.
- An endless tray, where your hearts carry over from board to board.
- A new daily tray every day, a calendar to fill, and a streak that survives a missed day or two.
- Three small goals a day.
- Board looks to earn by playing: walnut, cherry and painted wood, charcoal felt and brass corners.
- 22 trophies, personal bests and a stats page.

PLAY YOUR WAY
- No ads and no in-app purchases.
- Works offline. No account needed.
- Light and dark themes, three text sizes and left-handed buttons.
- Colour-blind patterns, reduced motion and screen reader names for every piece.
- A flat Simple board for older phones.

Take a breath, look for the free piece, and let them all slip out.

## What's new (max 500)

For the first release, in the release notes box of the test track and of production:

```
<en-US>
First release on Google Play.
- 150 levels and an endless tray.
- A new daily tray, a calendar, daily goals and streaks.
- Board looks and trophies to earn.
- Works offline, no ads.
</en-US>
```

## Category and tags

- App or game: Game
- Category: Puzzle
- Tags (up to 5): Puzzle, Block puzzle, Logic puzzle, Sliding puzzle, Brain teaser. The names come from a [published list of Play tags](https://www.apptweak.com/en/aso-blog/complete-list-of-available-google-play-store-tags) from September 2024, because the full list shows only in the console. Skip any you can't find there.

## Contact details

- Email: your developer contact email (required, shown publicly)
- Website: https://nikhil914.github.io/
- Privacy policy URL: https://nikhil914.github.io/slip-out/privacy/

## Graphics (in graphics/)

| Asset | File | Alt text |
| --- | --- | --- |
| App icon | icon-512.png | |
| Feature graphic | feature-graphic.png | The name Slip Out beside a wooden tray of coloured arrow blocks, one sliding out. |
| Screenshot 1 | screenshot-1-board.png | A wooden tray of coloured arrow blocks with two round pieces. |
| Screenshot 2 | screenshot-2-check-the-path.png | Holding a block shows which piece is in its way. |
| Screenshot 3 | screenshot-3-big-board.png | The largest board, 10 by 12, in the dark theme. |
| Screenshot 4 | screenshot-4-perfect-clear.png | The results screen with three stars and no bumps. |
| Screenshot 5 | screenshot-5-levels.png | The level path with stars for each level. |
| Screenshot 6 | screenshot-6-daily-goals.png | Three daily goals, each with a swap button. |
| Screenshot 7 | screenshot-7-looks.png | Wood and felt looks for the board. |
| Screenshot 8 | screenshot-8-home.png | The home screen with Continue, Daily tray and Today's goals. |

The screenshots are 1080 x 1920. The same files can go in the 7-inch and 10-inch tablet slots, which ask for 9:16 pictures of at least 1080 px. They show the phone layout.

Redraw them with:

```sh
godot --headless --path . --import
xvfb-run godot --path . --rendering-driver opengl3 res://tools/store_art.tscn
xvfb-run -s "-screen 0 1080x1920x24" godot --path . --rendering-driver opengl3 --resolution 1080x1920 res://tools/store_shots.tscn
```
