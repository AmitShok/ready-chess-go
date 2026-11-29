# Web release and itch.io

The game is released as a web build that runs in the browser on computers, phones and tablets, from the same upload.

## Build

```powershell
powershell -File tools/export_web.ps1
```

This imports the project, exports the **Web** preset (`export_presets.cfg`) with Godot 4.7's official templates, checks that nothing went wrong, and packs:

- `builds/web/`: the exported game (`index.html`, `index.js`, `index.wasm`, `index.pck` and small icons)
- `builds/ReadyChessGo-Web.zip` (about 11 MB): **the file to upload to itch.io**, with `index.html` at the root

`builds/` isn't committed to Git. After any change to the game, rebuild and upload the new zip; pushing to GitHub doesn't update the itch.io page.

The build is **single-threaded**, so it needs no special server headers. It runs on itch.io and any static HTTPS host.

## Upload to itch.io

1. On itch.io: **Upload new project** (or edit the existing one).
2. **Kind of project:** HTML.
3. **Uploads:** upload `builds/ReadyChessGo-Web.zip`, then tick **This file will be played in the browser**.
4. **Embed options:**
   - **Viewport dimensions:** 960 x 540 (16:9, the game's desktop shape).
   - **Mobile friendly:** ticked. **Orientation:** Default (the game plays upright *and* sideways).
   - **Automatically start on page load:** ticked. The game shows its own PLAY screen, so players don't have to press two start buttons.
   - **Fullscreen button:** ticked.
   - **SharedArrayBuffer support:** leave it **off** (the build doesn't use threads, and turning it on can break the game in some browsers).
   - **Enable scrollbars:** off.
5. **Cover image:** `docs/itch/cover.png` (630 x 500). Screenshots: anything in `docs/screenshots/` (e.g. `play_start.png`, `look_grave_ghost.png`, `portrait_play.png`, `customize_pieces.png`).
6. Save, then **View page** and play it once on a computer and once on a phone before making the page public.

To remake the cover after visual changes: render the screenshots (`tests/capture.tscn`, see the README), then `powershell -File tools/make_cover.ps1`.

## Play the build locally

Godot web builds can't run from `file://`. Serve the folder:

```powershell
node tools/serve_web.js
```

Then open `http://localhost:8038`. In Chrome's device toolbar (F12, then Ctrl+Shift+M) you can try phone screens.

## How the web page works

`web/shell.html` is the page around the game (the export preset's custom HTML shell). It's built like the Vertical Billiard and Sugar Rush pages, which run correctly on iPhones:

- The canvas fills the page from the start, and the game only starts after **PLAY** (or **PLAY FULL SCREEN**) is tapped. That tap also unlocks sound in the browser.
- There is no "turn your phone" screen. The game rearranges itself when the phone turns.
- **Hebrew, Arabic and other right-to-left phones:** the page is marked English, left to right and *do not translate*, so Chrome won't translate or mirror it. Inside the game, `SaveData.force_english_layout()` locks the language to English and the layout to left to right. Without that, Godot mirrors every menu and moves punctuation (`CHECK!` became `!CHECK`) on phones set to Hebrew.
- Errors are shown on screen with **RELOAD**, because phones have no developer console. Add `?gldebug` to the address (or tap the title three times before PLAY) for a graphics report.

## Saves in the browser

Progress and settings save per browser and site. Every save goes to Godot's browser storage (IndexedDB) *and* straight into `localStorage`, and the newer copy wins on load. That way, closing the tab right after a run, or a browser that blocks IndexedDB for embedded games (iPhones on itch.io), doesn't lose progress. Saves don't sync between devices or browsers, and clearing site data or private browsing removes them.

When the tab or app is hidden (another tab or app, or the phone is locked), the game pauses and saves.

## Checked

- `tools/export_web.ps1` exports without errors, and the zip has `index.html` at the root.
- In a real browser (the desktop app's browser pane), at desktop size and at a 375 x 812 phone size with touch: the start page, PLAY, the title (portrait layout on the phone), starting a run, moving by clicking/tapping a square, the touch pause button, no console errors, and the save reaching `localStorage`.
- Not yet checked on a physical phone or in Safari. Try it on your own phone (with Hebrew set) before announcing mobile support.
