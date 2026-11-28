# Ready Chess Go: design

## Pitch

An endless lane-crossing game where you are a chess piece. The hook is that your movement *is* the piece: a knight can only leap in Ls (and over anything), a rook only slides straight, a pawn can never retreat. Every lane hazard is chess-themed, and the whole thing looks like a cursed PlayStation game found in a crypt. The name plays on "ready, set, go": the countdown bell literally calls **READY... CHESS... GO!**

## Core loop

1. Pick a piece on the title screen.
2. Countdown bells, then you're on e1.
3. Each move, the legal squares are outlined. Pick one (click, or aim with the keys). The piece lifts and lands.
4. Score is the furthest rank reached. Die and you get CHECKMATE with the cause, the rank, your best and anything you unlocked.

Runs are short and restart instantly (R or Space on the game over panel).

## Rules decisions

| Decision | Why |
| --- | --- |
| Sliding pieces (bishop, rook, queen) are capped at 3 squares | Unlimited slides would cross whole patrol stretches in one move. 3 still makes them feel powerful. |
| Pawns get forward, both forward diagonals and a double step, every turn | Real pawns only capture diagonally. Here there's nothing to capture, so the diagonals become the pawn's only dodge. The double step is always allowed (not just the first move) so pawns can clear a pair of patrol ranks. A wall in front blocks the double step, as in chess. |
| Knights jump over obstacles; sliders are stopped by them | Straight from chess, and it makes the knight a different game: it ignores walls but can only land on specific squares. |
| You can't land on an obstacle square | Obstacles act like your own pieces: occupied squares. |
| Pieces are only vulnerable when they've landed | Like a piece lifted by a hand. It also means a well-timed knight leap over a passing rook works. |
| You may jump out over the abyss with no slab there | The red outline warns you, but timing a jump to meet a drifting slab is the skill. |
| Landing from a slab onto a solid rank snaps to the nearest square | You always stand on a square. Riding a slab gives you a fractional file until you leave it. |
| Back moves are limited to 8 ranks below your best | Stops pointless retreating; the Hand stops it sooner anyway. |
| Promotion turns you into a random other piece (never a pawn) for the rest of the run | A gamble that changes how the rest of the run plays. Records stay with the piece you chose. |

## The Hand (the scroll pressure)

The camera creeps forward from your first move (0.30 ranks/s, up to 0.85 at full difficulty), and jumps ahead whenever you get in front of it. Fall 0.8 ranks behind it and the Hand's shadow spreads over your piece, a heartbeat speeds up, and red bleeds in from the screen edges. At 2.7 ranks behind, the Hand reaches down and takes you. The framing was tuned so your piece is always on screen when this happens: the camera pans back to watch the grab.

## Lane generator

`scripts/core/lane_gen.gd` is seeded per run. Segments alternate between plain ranks and a hazard stretch:

- After any hazard, 55% chance of 1 to 2 plain ranks.
- Otherwise a hazard: Queen's Line (16%, from rank 15), abyss (30%, from rank 9), patrol (the rest).
- Patrol stretches grow from 1 to 2 ranks up to 1 to 5 at full difficulty; abyss stretches 1 to 2 up to 1 to 4.
- Difficulty is `rank / 220`, clamped. It speeds patrols, shortens slab gaps' safety and Queen gaps.
- Ranks 0 to 3 are always plain; rank 0 is empty. A plain rank never has more than 4 obstacles, so at least 5 files stay open.

Movers live on a 26-unit loop that's wider than the view, so they enter and leave off-screen.

## Art

- 480 x 270, integer-scaled. PS1 vertex snapping, affine texturing, per-vertex lighting, 22-level colour with Bayer dithering (`shaders/`).
- Palette: bone marble, ebony, dried blood on the patrol ranks, cold blue moonlight, warm lantern and candle light, red eyes and lamps. Fog is near-black blue.
- Your piece is ivory with its own lantern so it's always the brightest thing on screen. The black queen glows red-hot so the biggest threat is always readable.
- The knight is the only asymmetric piece and is unreadable from behind, so it always faces left or right (whichever way it last moved), like the profile of a knight on a real board.
- The camera is locked to the board's centre so all nine files are always in view. It follows the creep line exactly, with no smoothing.

## Ideas not built yet

- Daily seed with a shared leaderboard.
- More lane types: a **castling** lane (a rook and king swap across the rank), **en passant** pawns that take you if you land beside them, a bishop lane with diagonal movers.
- Cosmetic piece sets (bone, obsidian, rusted iron) earned by milestones.
- Touch controls are already covered by tapping squares; a phone export preset would be the next step.
