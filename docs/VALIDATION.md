# Validation: 29 November 2026

Run with Godot 4.7 stable (official) on Windows. Rendered checks used the Compatibility renderer on an NVIDIA RTX 5060 Laptop GPU. All six suites run with `powershell -File tools/run_tests.ps1`. Every test uses an isolated save profile (`--save-profile=<name>`, writing `user://test_<name>.cfg`) and the Dummy audio driver, so the player's own save is never touched.

## Rules and board generator: 34 / 34 passed

`tests/rules_test.tscn` drives `ChessMoves` against a stand-in board and `LaneGen` directly.

- **Open board:** pawn (4 moves), knight (8), king (8), rook and bishop (12 each), queen (24); no move lands on its own square.
- **Edges:** king in a corner of rank 0 has 3 moves; the a-file bishop only goes right; the back-move limit holds; nothing lands past the last generated rank.
- **Blocking:** a wall stops the pawn's step and double step but not its diagonals; walls stop rook slides; the knight jumps a full ring of walls but can't land on one; a walled-in king has no moves.
- **Abyss:** you may step out over the abyss; from a drifting slab, a solid rank snaps you to a square while moving along the abyss keeps the fractional file; no landing off the side.
- **Aiming:** the knight's default advance is a long forward L, the king's is straight ahead; the arrow-key cursor picks the expected squares; squares are named in chess notation.
- **Generator:** same seed, same board (400 ranks); first four ranks plain; rank 0 empty; all four lane types appear; never more than 4 obstacles on a rank; every patrol has movers; every abyss has at least two slabs; difficulty runs 0 to 1.

## Gameplay: 58 / 58 passed

`tests/gameplay_test.tscn` instantiates the real `scenes/game.tscn` and steps it at 60 fps on hand-built ranks.

- **Unlocks:** a new game starts with only the pawn (selected on the setup screen); the other pieces unlock in order of power (king 30, knight 60, bishop 100, rook 150, queen 220); rank 30 earns the king but not the knight, and the panel announces it.
- **Main menu:** no piece buttons; PLAY opens the game setup screen (where locked pieces show what earns them); BACK returns.
- **Title and countdown:** opens on the title; locked pieces show their unlock rank; PLAY starts READY, CHESS, GO! in order, then play.
- **Moving:** start on e1; the camera waits for the first move; the king has 5 moves on rank 0; illegal moves and moves mid-hop are refused; landing updates the rank, score and square name; a column blocks a square but not its diagonal.
- **Patrols:** landing on a rook is a capture; the game over panel names the cause and rank; an empty patrol square is safe until a rook slides into you.
- **Abyss:** open abyss is a fall; a slab is safe, you stand on one of its squares, it carries you, and riding it past the i-file sweeps you off.
- **Queen's Line:** a CHECK! warning comes before the queen takes you; crossing after she has passed is safe.
- **The Hand:** the camera creeps after the first move; dawdling raises the danger; the Hand takes you, carries the piece away, and the panel reads REMOVED FROM PLAY.
- **Promotion:** a pawn landing on gold is promoted; the square is used up; records stay with the chosen piece.
- **Pause:** pausing freezes the board and the creep; resuming carries on; switching to another tab or app pauses the run.
- **Brightness:** starts at 1.0; Options opens on the brightness slider; moving it changes the screen shader at once; it stops at its maximum; it's saved.
- **Mouse:** clicking a projected square picks that move; clicking empty sky picks nothing.
- **Records:** a finished run is recorded, rank 25 unlocks the bishop (not the rook), the panel announces it, and it's on disk in the isolated test file.

## Saving and loading: 62 / 62 passed

`tests/save_test.tscn` saves, then reads the file back with a second, separate SaveData (what the next launch would see).

- **Round trip:** all 9 settings (brightness, four volumes, mute, fullscreen, screen shake, dither filter) and all 10 progress values (best per piece, overall best, runs, total ranks, last piece, UNLOCK EVERYTHING, challenge counters, piece set, board, sky) come back exactly; unlocks follow from the loaded progress, judged on the file's own data.
- **Safe writes:** no temporary file is left behind; the previous save is kept as a backup; a damaged save and a missing save both fall back to the backup; with nothing at all, the game starts fresh.
- **Browser copy (web):** with the save file and backup gone, the localStorage copy brings progress back; a newer browser copy beats an older file, and a newer file beats an older browser copy.
- **Bad values:** volumes and brightness are clamped, wrong types keep their defaults, unknown pieces and negative bests are dropped, the overall best is never below a piece's best, counters can't go negative, an unknown last piece falls back to the knight; bad challenge counters are dropped; an unknown look, or one the file hasn't earned, falls back to the default.
- **From the game:** an options change is saved at once (no need to press BACK); toggles too; mute is remembered; the chosen piece is saved as the run starts; restarting, resigning and closing the window mid-run all record the run's best rank; a run with no moves isn't counted; a checkmate is recorded once, not again when you play on.

## Modes, coins and the shop: 50 / 50 passed

`tests/modes_test.tscn` plays the new features on the real game scene.

- **Look:** brightness defaults near the top of its range; the black pieces have a rim light, your piece doesn't.
- **Menus:** the main menu is a column of buttons; PLAY opens setup; Classic/Shifting are exclusive and Hard toggles on either; START begins the run with the chosen piece and modes, and the choice is remembered.
- **Shifting:** the HUD announces a different next piece; after 3 moves you're still the same piece; on the 4th you become the announced one and a new one is announced.
- **Hard:** only the cursor is shown; an illegal move is refused, pulls the Hand a rank closer and warns ILLEGAL MOVE; the cursor stays where you tried and moves freely; a legal move works; clicking finds any square.
- **Coins:** landing picks a coin up (HUD counts it); a gem is worth 5; coins are banked at the end of the run; the generator scatters coins and the odd gem.
- **Shop:** can't buy without enough coins; power-ups can be bought; every piece but the pawn is sold, steeply; a bought piece unlocks and shows as owned.
- **Power-ups in play:** one of each is used per run and shown on the HUD; Lucky Coin doubles coins; Hourglass slows the creep; Second Chance revives you on a safe plain rank, untouchable for a moment, once; the checkmate panel shows the mode and coins.
- **Bests per mode:** a Shifting + Hard run records its own best but not the Classic per-piece best.
- **Buying looks:** a locked look offers BUY; buying unlocks and equips it; without enough coins nothing happens.

## Customization and challenges: 54 / 54 passed

`tests/customize_test.tscn` covers the catalog, the challenges, both Options buttons, the looks on the live world and the Customize screen.

- **Catalog:** 9 sets, 7 boards, 6 skies; unique ids; the first of each is a free default; every other has a valid challenge; every texture and mesh it names exists (all 3 carved styles for all 6 pieces).
- **Challenges:** a new game has only the defaults; 5 runs earn Snowfall but not Bone & Blood, which shows "Play 10 runs (5/10)"; a run's counters unlock what they earn and are saved; unknown counters are ignored; locked looks can't be equipped, earned ones can.
- **Unlock and reset:** UNLOCK EVERYTHING opens all pieces and looks and is saved; RESET PROGRESS locks everything again, wipes bests, runs and counters, restores the default looks and keeps the settings.
- **On the world:** a set repaints your piece and the black pieces and recarves both (eyes follow the new shape) while statues and the crown keep theirs; Infernal adds lava and embers, Grave & Ghost the ghost effect, Starlight the stars; the default set has no effect or sparks; a board retextures every square; a sky changes fog, light and particles; the Crypt is untouched.
- **Customize screen:** opens on the piece sets with the equipped one marked and padlocks on locked ones; a locked pick previews but doesn't equip and says how to earn it; switching tabs puts the equipped look back; BACK returns to the title with the board centred.
- **Options:** both buttons ask first with NO focused; NO changes nothing; YES unlocks (button becomes ALL UNLOCKED, title shows every piece) or resets (locks return, default looks back on the board).
- **In play:** crossing a patrol, an abyss and a Queen's Line counts each, a promotion counts, and how a run ends counts.

## Phones, tablets and touch: 112 / 112 passed

`tests/view_test.tscn` resizes the window to real device shapes (headless Godot supports this) and drives the real scene.

- **Orientation:** tall screens are portrait, wide and square ones landscape.
- **For each of** a phone in portrait (540 x 1170, 19.5:9), the same phone in landscape, a 4:3 tablet both ways and a desktop window:
  - the right camera is chosen, the PS1 resolution follows the screen, and the screen is filled edge to edge
  - all nine files are on screen; the rank where the Hand strikes is on screen; at least 9 ranks ahead are visible in portrait and 5 in landscape
  - your piece sits low on the screen (between half and 90% of the height)
  - a square is at least 40 physical pixels wide
  - the title, options, customize and checkmate panels fit on screen, a picked look is scrolled into view, and your piece stays visible beside the Customize panel
- **Touch:** real screen-touch events (turned into clicks by Godot, as on a phone): the pause button shows; tapping a marked square moves there; a slightly-off tap still counts; a tap far from any marked square does nothing; the on-screen pause button pauses and a tapped RESUME carries on.
- **Scrolling by touch (Customize list, portrait phone):** the list is long enough to scroll and its bar is thumb-wide; dragging up from a button scrolls with the finger without picking that look, and the drag ends on lift; dragging down scrolls back; a flick keeps gliding, slows to a stop and never passes the end; a drag starting outside the list does nothing; a plain tap still picks; a real mouse drag scrolls too; keyboard focus on the last look scrolls it into view.
- **A phone set to Hebrew:** the game starts in English; with the locale switched to Hebrew the layout stays left to right, piece buttons keep their order, the score stays top-left, option names stay left of their sliders, and labels read left to right.
- **Rotating mid-run:** turning the phone sideways switches camera without disturbing the run, tapping still works, and turning it back returns to portrait.

## Web build

`tools/export_web.ps1` exports the Web preset and packs `builds/ReadyChessGo-Web.zip` (about 11 MB). The real build was served locally and played in the desktop app's browser pane:

- **Desktop size:** the start page and PLAY; the title screen (QUIT correctly hidden on the web); a run; clicking a marked square moves the knight; no console errors.
- **Phone size (375 x 812, touch emulated):** the start page fits; the title uses the portrait layout; the game detects touch (the pause button and the tap hint); the portrait camera; tapping a square moves; the pause button pauses; no console errors; the save is in `localStorage`.
- Not checked: a physical phone, Safari, or the itch.io page itself.

## Rendered review

`tests/capture.tscn` renders a staged run with a real window and writes `docs/screenshots/`. Each shot was reviewed by eye. Fixes made from that review:

- The camera was too low: when the Hand struck, the piece was already off the bottom of the screen. The camera is now steeper (11 up, 5.6 back, 40° FOV) with less look-ahead, and the Hand line moved from 3.2 to 2.7 ranks, so the piece is always visible; the camera also pans back to watch the grab.
- The knight read as a flat slab from behind. It now always faces left or right, in profile.
- The Hand's forearm pointed away from the camera and read as a pale streak; it now reaches in from the viewer's side.
- The charging black queen was nearly invisible in the fog; she is now bigger and lacquered red-hot.
- Black pieces were slightly brightened with a cold sheen, and their eyes enlarged.
- A stale "PROMOTED" toast could carry into the next run; it is now cleared on restart.
- Brightness (added later): `brightness_default.png` and `brightness_1_6.png` show the same frame. At 1.6 the black pieces and the scenery past the board's edge become readable, while the fog and blacks stay dark.

Customization (added later): the Customize screen in all three tabs and six full looks in play (`customize_*.png`, `look_*.png`) were reviewed. Fixes from that review: the item buttons were widened (GOLD & OBSIDIAN was clipped), and Starlight was brightened with a denser starfield (it read as a near-black piece).

Phones (added later): portrait and landscape phone screenshots (`portrait_*.png`, `phone_landscape_*.png`) were reviewed. Fixes from that review and the view test: the title tagline now wraps in portrait, the Customize tabs and list were narrowed to fit a 270-pixel-wide screen, the portrait list gets the spare height and scrolls to the picked look.

Modes, coins and shop (added later): the new main menu, setup, shop, coins in play, Shifting and Hard were reviewed in screenshots, in landscape and portrait. Fixes from that review: coins and gems were enlarged to read on phones, and the Hard mode hint no longer says "marked square".

## Known limits

- Leaked-object warnings at exit in headless runs come from shared meshes and materials cached for the whole session (`Kit`). They are harmless.
- Not yet checked: the web build on a physical phone or in Safari, and gamepad input on real hardware (bindings are in `SaveData._setup_input`).
