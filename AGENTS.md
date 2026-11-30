# Ready Chess Go: project instructions

## Workflow

- Godot 4.7 (GL Compatibility). Run Godot only through `tools/godot.ps1` (it uses the Desktop copy of 4.7). Never stop other Godot processes: the owner's editor may be open.
- After any change, run `powershell -File tools/run_tests.ps1` and keep every suite green. Tests use `--save-profile=<name>` and the Dummy audio driver; never write to the player's real save (`user://ready_chess_go.cfg`).
- When visuals change, re-render `docs/screenshots/` with `tests/capture.tscn` and look at them before calling the change done.
- Keep `README.md` (pieces, lanes, controls, saves, structure) and `docs/VALIDATION.md` current in the same change.
- Commit each finished, tested change with a descriptive message and push it to https://github.com/AmitShok/ready-chess-go.git (branch `main`, remote `origin`). Never force-push.
- Any new setting or progress value must be added to `SaveData.save()` and `_read()` (with validation) and to `tests/save_test.gd`.
- The main menu is only a column of buttons; mode and piece are chosen on the setup screen (`scenes/ui/setup.tscn`). New modes go there, keep their own bests via `SaveData.mode_key()`, and need checks in `tests/modes_test.gd`.
- New piece sets, boards and skies go in `scripts/core/cosmetics.gd` (with a challenge, unless it's a default); board textures come from `tools/art_themes.lua`. Keep the original look as the first entry of each category. `tests/customize_test.gd` checks every asset the catalog names exists.

- Web release: `tools/export_web.ps1` builds `builds/ReadyChessGo-Web.zip` for itch.io (guide in `docs/EXPORTING.md`). Keep the build single-threaded. Test it with `node tools/serve_web.js` in a browser at desktop and phone sizes.
- The game is English only and must always lay out left to right (`SaveData.force_english_layout()`, `internationalization/rendering/root_node_layout_direction`, and the `dir="ltr" translate="no"` page in `web/shell.html`). The owner's phone runs Chrome in Hebrew.

## Art and audio

- Art direction: PS1 gloom. 480 x 270 viewport, vertex snapping, affine textures, per-vertex light, dithered low colour, heavy fog. Keep new materials on the `psx_*` shaders.
- Pixel textures and icons come from the Aseprite Lua scripts in `tools/art_*.lua` (masters kept in `assets/source/`). Meshes and materials come from `tools/build_models.gd`. Sounds come from `tools/build_sfx.gd`. Rebuild everything with `tools/build_all.ps1`.
- UI is laid out as nodes in `scenes/game.tscn`, not built in code.
- The camera stays locked to the board's centre with no smoothing or lag, and the player's piece must always be on screen.
- The game must stay fully playable by touch in portrait and landscape. Camera setups live in `VIEWS` in `scripts/game.gd`; every menu has a `set_portrait()`. Any new screen or HUD element needs a portrait layout, and `tests/view_test.gd` must cover it (it checks every panel fits on phone and tablet screens).
