<div align="center">

<img src="assets/textures/game_icon.png" alt="Ready Chess Go icon" width="96">

# READY CHESS GO

### The board never ends. Move as your piece moves.

An endless **lane-crossing game** on a cursed chessboard, in the style of an old PlayStation game.<br>
You are one chess piece, and you may only ever move the way that piece moves.

![Godot 4.7](https://img.shields.io/badge/Godot-4.7-478CBF?logo=godotengine&logoColor=white)
![GDScript](https://img.shields.io/badge/GDScript-typed-355570)
![Platform](https://img.shields.io/badge/platform-Windows%20%7C%20web%20%7C%20mobile-0078D6)
![Status](https://img.shields.io/badge/status-in%20development-f2c440)

<img src="docs/screenshots/play_start.png" alt="The first ranks of the board" width="860">

</div>

---

## About

A bell rings: *READY... CHESS... GO!* You are a single ivory piece at the bottom of a chessboard that goes on forever into the fog. Black rooks slide across the ranks. Files of black pawns march past. Whole ranks have crumbled into the abyss, leaving broken squares drifting over the dark. On the crimson runners a bell tolls, and the black queen charges. Move only as your piece is allowed to, keep advancing, and don't dawdle: somewhere above the board is a hand, and it removes pieces that stop playing.

## How to play

The main menu is **PLAY**, **CUSTOMIZE**, **SHOP**, **OPTIONS** and **QUIT**, with your coins and best rank underneath. **PLAY** opens the game setup screen: pick a mode (**CLASSIC** or **SHIFTING**, with **HARD** on or off) and your starting piece, then **START**. It shows your best for that exact mode and piece. After a checkmate, **PLAY AGAIN** repeats the same setup and **CHANGE GAME** goes back to it.

| Control | Action |
| --- | --- |
| **Mouse** | Click any marked square to move there (hovering aims) |
| **Arrows / WASD** | Move the aim between legal squares (in Hard mode: one square at a time, anywhere) |
| **Space / Enter** | Move to the aimed square (gold brackets). With no aim it advances one rank |
| **Esc / P** | Pause (Esc also backs out of menus) |
| **R** | Restart the run |
| **M** | Mute |
| Gamepad | D-pad / left stick aim, A moves, Start pauses, Y restarts |
| **Touchscreen** | Tap a marked square to move there; the **II** button (top right) pauses |

Every legal square is outlined. A **red** outline over the abyss means there's no slab there *right now*: you can still jump, and you'd better time it.

## Modes

| Mode | What changes |
| --- | --- |
| **Classic** | You stay the piece you chose. |
| **Shifting** | Every 4 moves your piece turns into a different one. The HUD announces the next piece in advance (**SHIFT IN 2 > ROOK**) so you can plan for it. |
| **Hard** (add to either) | Nothing is marked. Aim anywhere and move. If your piece can't legally reach that square, it's an **ILLEGAL MOVE**: the screen flashes red and the Hand lurches a rank closer. |

Each mode keeps its own bests, for every starting piece. The per-piece bests that some challenges use count Classic runs.

## Coins and the shop

Coins lie on some squares, mostly on plain ranks but sometimes on patrol ranks and the Queen's Line, where grabbing them is a risk. Land on one to pick it up. A rare red **gem** is worth 5. Your coins are banked when the run ends (restarting or resigning counts too).

**SHOP** (main menu):

| Item | Price | What it does |
| --- | --- | --- |
| Second Chance | 40 | The first time you're taken, you rise again on a safe square a little way back, untouchable for 2 seconds |
| Hourglass | 25 | The Hand creeps 40% slower for the whole run |
| Lucky Coin | 20 | Every coin and gem is worth double for the run |
| King / Knight / Bishop / Rook / Queen | 250 / 500 / 800 / 1200 / 1800 | Play the piece now instead of reaching rank 30 / 60 / 100 / 150 / 220 first |

You can own several of each power-up. One of each owned power-up is used up automatically at the start of your next run, and the HUD shows which are active.

Every locked look in **Customize** also has a **BUY** button (50 to 350 coins) as an alternative to its challenge.

## Play in the browser (itch.io)

One web build plays on computers, phones and tablets. Build it and get the itch.io upload with:

```powershell
powershell -File tools/export_web.ps1
```

That makes `builds/ReadyChessGo-Web.zip`, which you upload to itch.io as an HTML game. The full upload settings (mobile friendly, orientation, cover image) are in [docs/EXPORTING.md](docs/EXPORTING.md), and the cover is `docs/itch/cover.png`. The game is English only and always lays out left to right, even on phones and browsers set to Hebrew or Arabic. In the browser, progress saves to both IndexedDB and localStorage, and the game pauses when you switch tabs or apps.

## Phones and tablets

The game plays fully by touch, held upright or sideways, and switches live when you rotate the device.

| | Portrait | Landscape |
| --- | --- | --- |
| Resolution | 270 x 480 (PS1 pixels stay the same size) | 480 x 270 |
| Camera | Higher and steeper, field of view fitted to the screen's *width* so all nine files always fit; shows about twice as many ranks ahead; your piece sits in the lower third | The original framing |
| Menus | Pieces 3 per row, buttons 2 per row, Options in one column, Customize across the bottom with a scrolling list | As on desktop |

- **Taps** snap to the nearest marked square on screen within most of a square's width, so you don't have to hit it exactly, and tapping a tall piece standing on a square still counts as that square. Squares are at least 40 physical pixels wide on phones.
- **Scrolling lists** (the Customize looks) follow your finger, keep gliding after a flick, and a drag never picks the look it started on. The scroll bar is wide enough for a thumb; the mouse can drag them too, and keyboard or gamepad focus scrolls them.
- On touchscreens the hint reads *TAP A MARKED SQUARE TO MOVE* and a **II** pause button appears in the top-right corner.
- The picture stretches to fill any screen shape edge to edge (tall 19.5:9 phones, 4:3 tablets) instead of showing black bars. On desktop you can try portrait mode by making the window taller than it is wide.

| | | |
| --- | --- | --- |
| <img src="docs/screenshots/portrait_play.png" width="250"> | <img src="docs/screenshots/portrait_title.png" width="250"> | <img src="docs/screenshots/portrait_customize.png" width="250"> |
| *Portrait play* | *Portrait title* | *Portrait Customize* |

<img src="docs/screenshots/phone_landscape_play.png" width="860">

*A phone held sideways (19.5:9): the same camera as desktop, with more board at the sides.*

## The pieces

You start with **only the pawn**. Every other piece is earned by reaching a rank (with any piece, in any mode), in order of power, and they come late: the queen needs rank 220, where the board reaches full difficulty. Each can also be bought in the Shop, at a steep price.

| Piece | Moves | Unlocked at | Shop |
| --- | --- | --- | --- |
| **Pawn** | Forward one, diagonally forward one, or a double step. Never sideways, never back. | From the start | - |
| **King** | One square in any direction. | Rank 30 | 250 |
| **Knight** | The L. Jumps over anything standing in the way. | Rank 60 | 500 |
| **Bishop** | Diagonals, up to 3 squares. Columns and statues stop it. | Rank 100 | 800 |
| **Rook** | Straight lines, up to 3 squares. Columns and statues stop it. | Rank 150 | 1200 |
| **Queen** | Any line, up to 3 squares. | Rank 220 | 1800 |

Sliding pieces are capped at 3 squares so they can't fly across the whole board in one move. Best ranks are kept for each piece. A promotion square can still turn a pawn into any other piece for the rest of a run, so you get a taste of the locked pieces early.

## The board

| Rank | What happens |
| --- | --- |
| **Plain ranks** | Bone and ebony marble. Broken columns, fallen stone pieces, gravestones and candelabras stand on some squares and block them. |
| **Patrol ranks** | Blood-stained squares. Black rooks slide across fast; files of two or three black pawns march across slowly. Be on their square and you're taken. Their red eyes glow through the fog. |
| **The abyss** | The rank has fallen away. Broken slabs of board drift across, alternating direction rank to rank. Land on one and it carries you. Ride it past the a- or i-file and you're swept off. |
| **The Queen's Line** | A crimson runner between two iron lamps. The lamps turn red, a bell tolls (and **CHECK!** flashes if you're standing on it), then the black queen tears across the whole rank. |
| **Promotion squares** | Rare gold squares with a floating crown. Land on one and you're promoted to a random other piece for the rest of the run. A pawn's best friend. |
| **Gravestones** | Every tenth rank has one at the edge of the board, carved with the rank number. |

The board gets harder as you climb: faster patrols, longer patrol stretches, shorter slabs with wider gaps, more frequent charges. It tops out at rank 220.

### The Hand

The camera starts creeping forward once you make your first move, and speeds up the higher you get. Fall behind it and the Hand's shadow spreads over your piece while a heartbeat speeds up and the screen bleeds red. Fall too far behind and the Hand reaches down out of the dark, closes around your piece and lifts it off the board. **REMOVED FROM PLAY.**

## Customize

**CUSTOMIZE** on the title screen opens a panel with three tabs: **PIECES**, **BOARD** and **SKY**. Every pick shows at once on the board beside the panel. Locked looks can still be previewed; they show the challenge that earns them and how close you are (e.g. *Play 10 runs (4/10)*). The first look in each tab is the original game's and is always yours.

### Piece sets

Each set restyles your piece *and* the black pieces, in one of three carved styles: **classic** (10-sided, lathe-turned), **gothic** (8-sided, tall and slim, a spire on every crown and a thorned collar) or **runestone** (5-sided, squat, like idols chipped from rock).

| Set | Style | Look and effect | Challenge |
| --- | --- | --- | --- |
| Ivory & Ebony | Classic | The original | - |
| Bone & Blood | Classic | Bleached bone against a blood-red army | Play 10 runs |
| Marble & Rust | Runestone | Marble idols against rusted iron | Cross 30 ranks of the abyss |
| Jade & Onyx | Gothic | **Effect:** an inner light breathes through the jade | Be promoted 5 times |
| Gold & Obsidian | Gothic | **Effect:** a band of light sweeps over the gold; the obsidian glints violet | Reach rank 75 |
| Frost & Shadow | Runestone | **Effect:** icy shimmer and glinting pixels, plus drifting frost | Cross 15 Queen's Lines |
| Grave & Ghost | Classic | **Effect:** your piece dithers in and out of being (PS1 screen-door transparency), trailing wisps; gravestone soldiers | Be taken by the Hand 5 times |
| Infernal | Gothic | **Effect:** lava cracks that glow and flow, rising embers | Reach rank 150 |
| Starlight | Runestone | **Effect:** a starfield fixed to the screen shows through the piece, like a window into space | Reach rank 60 as the knight |

### Boards

| Board | Pattern | Challenge |
| --- | --- | --- |
| Crypt Marble | Bone and ebony marble (the original) | - |
| Ashen Slate | Grey slate flags | Reach rank 20 as the pawn |
| Overgrown | Slate swallowed by moss | Play 25 runs |
| Frozen Lake | Fractured ice | Reach rank 50 |
| Old Walnut | Planks with knots and nail heads | Climb 500 ranks in total |
| Bloodstone | Red and black marble | Cross 100 patrol ranks |
| Gilded | Marble veined with gold leaf | Reach rank 50 as the king |

### Skies

Each sky sets the fog, the ambient light, the moonlight and what drifts in the air.

| Sky | Atmosphere | Challenge |
| --- | --- | --- |
| The Crypt | Cold blue dark, pale moon (the original) | - |
| Snowfall | Grey winter light, falling snow | Play 5 runs |
| Blood Moon | Red moon and fog, embers on the wind | Be struck by the black queen 3 times |
| Will-o'-Wisps | Green marsh haze, drifting wisps | Fall into the abyss 10 times |
| Ashfall | Burnt-orange haze, falling ash | Climb 1000 ranks in total |
| The Void | No fog: the board floats among the stars | Cross 75 ranks of the abyss |

A hazard rank counts as *crossed* once you've moved past it. Every run counts toward the challenges, including runs you restart or resign. The game over panel lists anything a run has just earned.

### Unlock everything / reset progress

**Options** has two buttons, each with a confirmation (NO is selected by default):

- **UNLOCK EVERYTHING:** every piece, set, board and sky becomes yours without the challenges. It stays unlocked between sessions.
- **RESET PROGRESS:** erases bests, runs, challenge counters and unlocks, and puts the original looks back. Your settings (volumes, brightness, etc.) are kept.

| | |
| --- | --- |
| <img src="docs/screenshots/customize_pieces.png" width="420"> | <img src="docs/screenshots/customize_board.png" width="420"> |
| *Pieces tab: Gold & Obsidian* | *Board tab: Frozen Lake* |
| <img src="docs/screenshots/look_infernal.png" width="420"> | <img src="docs/screenshots/look_grave_ghost.png" width="420"> |
| *Infernal on Bloodstone under Ashfall* | *Grave & Ghost on Overgrown with Will-o'-Wisps* |
| <img src="docs/screenshots/look_frost_shadow.png" width="420"> | <img src="docs/screenshots/look_starlight.png" width="420"> |
| *Frost & Shadow on Frozen Lake in Snowfall* | *Starlight on Gilded in the Void* |

## Screenshots

| | |
| --- | --- |
| <img src="docs/screenshots/setup.png" width="420"> | <img src="docs/screenshots/shop.png" width="420"> |
| *Game setup: mode and piece* | *The shop* |
| <img src="docs/screenshots/coins.png" width="420"> | <img src="docs/screenshots/hard_illegal.png" width="420"> |
| *Coins and a gem on the board* | *Hard mode: an illegal move* |
| <img src="docs/screenshots/title.png" width="420"> | <img src="docs/screenshots/patrol.png" width="420"> |
| *Title: pick your piece* | *A knight's legal moves among the patrols* |
| <img src="docs/screenshots/promotion.png" width="420"> | <img src="docs/screenshots/queen_charge.png" width="420"> |
| *Promoted on a gold square; the abyss ahead* | *The black queen charges the Queen's Line* |
| <img src="docs/screenshots/hand_shadow.png" width="420"> | <img src="docs/screenshots/hand_grab.png" width="420"> |
| *Dawdling: the Hand's shadow and the red bleed* | *Removed from play* |
| <img src="docs/screenshots/game_over.png" width="420"> | <img src="docs/screenshots/options.png" width="420"> |
| *Checkmate* | *Options* |

## Art direction: PS1 gloom

Everything is rendered at **480 x 270** and scaled up with whole-pixel steps, then finished the way PlayStation hardware drew things:

- **Wobbling vertices:** every vertex snaps to a coarse screen grid (`psx_snap_res`, a global shader uniform), so edges swim as the camera moves.
- **Affine texture warping:** textures are interpolated without perspective correction.
- **Per-vertex lighting** (Gouraud) and nearest-neighbour 32 x 32 pixel textures.
- **Low colour depth and ordered dithering:** a whole-screen pass crushes colour to a few levels per channel and hides the banding with a 4 x 4 Bayer pattern, like the PS1's dither hardware. It can be switched off in Options.
- **Gloom:** thick exponential fog, a cold drained grade, a heavy vignette, a dim moon, warm candle and lantern light, and red eyes that shine through the fog.
- **Brightness:** **Options > Brightness** (0.7 to 2.2, default 1.6) lifts the shadows with a gamma curve, so dark pieces and scenery open up while the fog stays black. It's saved with your settings, and saves from before the change were moved up to the new default.
- **Enemy contrast:** the black pieces have a rim light, a glow around their silhouettes (blood red by default, a matching colour in each piece set), so they stand out from both light and dark squares.

| Default brightness | Brightness 1.6 |
| --- | --- |
| <img src="docs/screenshots/brightness_default.png" width="420"> | <img src="docs/screenshots/brightness_1_6.png" width="420"> |

## Sound

All sound is designed in code and baked to WAV by `tools/build_sfx.gd`: wooden pieces knocking on marble (modal synthesis), cast bronze bells for the countdown and the Queen's Line toll, a crack-and-slam for captures, a falling howl into the abyss, the Hand's groan and creaking knuckles, a heartbeat, a crypt ambience of wind and distant bells, and a slow organ dirge in A minor.

## Saves

Everything is kept in `user://ready_chess_go.cfg` (on Windows: `%APPDATA%\Godot\app_userdata\Ready Chess Go\`).

| Saved | When |
| --- | --- |
| **Settings:** brightness, master / effects / ambience / music volume, mute (M), fullscreen, screen shake, PS1 dither filter | The moment you change one |
| **Progress:** best rank for each piece, bests per mode, overall best, runs played, total ranks climbed, challenge counters, coins, UNLOCK EVERYTHING | When a run ends: checkmate, restart (R), resign, or closing the window mid-run |
| **Shop:** things bought (pieces, looks), power-ups owned | The moment you buy one (power-ups also when a run uses them) |
| **Looks:** equipped piece set, board and sky | The moment you pick one in Customize |
| **Last piece and modes played** | As soon as you start a run, so the setup screen picks them next time |

- **Safe writes:** each save goes to a temporary file first, the previous save is kept as `ready_chess_go.cfg.bak`, and only then is the new one swapped in. If the save is ever missing or damaged, the game loads the backup.
- **Checked on load:** out-of-range or wrong-type values (from a hand-edited or damaged file) are clamped or reset, so a bad file can't break the game.
- A run in progress isn't resumed after quitting (each run is a fresh, random board), but its best rank is always recorded.

## Project structure

```
assets/       textures (PNG), models (.res meshes), audio (WAV), fonts, source (.aseprite masters)
docs/         DESIGN.md, VALIDATION.md, screenshots/
resources/    PSX materials (.tres), UI theme
scenes/       game.tscn (the world, HUD and most menus), ui/setup.tscn, ui/shop.tscn
scripts/
  autoload/   save_data.gd (settings, records, input map), sfx.gd (audio)
  core/       chess_moves.gd (the rules), lane_gen.gd (seeded board generator, coins),
              cosmetics.gd (every unlockable look, its challenge and price), shop.gd (power-ups, piece prices)
  world/      board, lane, player_piece, piece_model, the_hand, move_markers, kit,
              looks.gd (puts a set / board / sky on the world), atmosphere.gd (particles)
  ui/         hud, title (main menu), setup (mode + piece), shop_menu, customize, options,
              pause_menu, game_over, touch_scroll
  game.gd     the run: states, camera creep, moves, deaths
shaders/      psx_lit, psx_unlit, psx_glow, psx_decal, psx_screen, psx_piece (set effects)
tests/        rules_test, gameplay_test, save_test, customize_test, modes_test (modes, coins, shop),
              view_test (phones, tablets,
              orientation, touch), capture (screenshots, desktop and phone)
web/          shell.html (the web page around the game)
tools/        build_art.ps1 + art_*.lua (Aseprite; art_themes.lua makes the boards), build_models.gd, build_sfx.gd,
              export_web.ps1 (itch.io zip), serve_web.js (local web server), make_cover.ps1,
              build_all.ps1, godot.ps1, run_tests.ps1
```

## Building the assets

Every generated asset can be rebuilt from source:

```powershell
powershell -File tools/build_all.ps1
```

That runs, in order: the Aseprite Lua scripts (`tools/art_*.lua`, each keeps an editable `.aseprite` master in `assets/source/`), a Godot import, `tools/build_models.gd` (the lathe-turned chess pieces, props, the Hand and every PSX material), `tools/build_sfx.gd`, then a final import. The chess pieces are turned from radius/height profiles exactly like real pieces, with flat facets, in all three carved styles.

## Tests

```powershell
powershell -File tools/run_tests.ps1
```

Six headless suites, each with its own isolated save profile and silent audio: the rules and board generator (34 checks), full gameplay on the real scene (58), saving and loading (62), customization and challenges (54), modes, coins and the shop (50), and phones, tablets, touch and Hebrew phones (112). 370 checks in all. A suite fails on any failed check, any script error, or if it never reports a result. See [docs/VALIDATION.md](docs/VALIDATION.md). Screenshots are re-rendered with:

```powershell
powershell -File tools/godot.ps1 --audio-driver Dummy res://tests/capture.tscn -- --save-profile=capture
```

## Credits

- Game, code, pixel art, models, sound and music: Floor 38 Studio
- Font: m6x11 by Daniel Linssen ([managore.itch.io/m6x11](https://managore.itch.io/m6x11)), free with attribution
- Built with [Godot Engine 4.7](https://godotengine.org)

> **Note:** phone and tablet play is verified with simulated screens and real touch events in the test suite, and the real web build was played in a browser at desktop and phone sizes. It hasn't been run on a physical phone or in Safari yet.
