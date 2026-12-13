Write the complete `main.lua` for a Love2D 11.5 game. Love2D 11.5 runs LuaJIT, so the code must be Lua 5.1 compatible (no `//` operator, no integer-only features). Output only the Lua code for main.lua.

Constants (top of file, local):
- WINDOW_W = 800, WINDOW_H = 600, SIZE = 50 (square side), SPEED = 300 (pixels per second)

State:
- `player = { x = 375, y = 275 }` (top-left corner of the square; this centers it). Make `player` a local table.

Functions (must exist with exactly these names and behaviour, as locals defined before use):
1. `readInput(isDown)` — `isDown` is a function that takes a key name ("left", "right", "up", "down") and returns true/false. Return `dirX, dirY` where each is -1, 0 or 1. Left gives dirX -1, right gives +1, both or neither gives 0. Up gives dirY -1, down gives +1, both or neither gives 0.
2. `updatePlayer(p, dirX, dirY, dt)` — move table `p` by `SPEED * dt` in the given direction. If both dirX and dirY are non-zero, scale both by 1/math.sqrt(2) so diagonal speed equals straight speed. Then clamp so the square stays fully inside the window: p.x between 0 and WINDOW_W - SIZE, p.y between 0 and WINDOW_H - SIZE. Modifies p in place, returns nothing.

Love callbacks:
- `love.load(args)`: if any element of `args` equals "--selftest", run the self-test (below) and quit. Otherwise do nothing special.
- `love.update(dt)`: `local dx, dy = readInput(love.keyboard.isDown)` then `updatePlayer(player, dx, dy, dt)`.
- `love.draw()`: background color (0.1, 0.1, 0.15); draw the square filled with color (0.3, 0.8, 1.0) at player.x, player.y, SIZE x SIZE; then in white draw the text "x=<x> y=<y>" at (10, 10) with x and y rounded to whole numbers, and "Arrow keys: move   Esc: quit" at (10, 30).
- `love.keypressed(key)`: if key is "escape", call `love.event.quit()`.

Self-test (function `runSelfTest()`, called from love.load when "--selftest" is given). Each case uses a fresh table `{ x = 375, y = 275 }` (never the global player) and calls updatePlayer with dt = 1/60 for the given number of frames. Print one line per case: "PASS <name>" or "FAIL <name> got x=<x> y=<y>". Compare numbers with a tolerance of 0.01. Cases:
1. "no input": dirX 0, dirY 0, 60 frames -> x 375, y 275
2. "right 1s": dirX 1, dirY 0, 60 frames -> x 675, y 275
3. "left clamps": dirX -1, dirY 0, 300 frames -> x 0, y 275
4. "right clamps": dirX 1, dirY 0, 300 frames -> x 750, y 275
5. "up clamps": dirX 0, dirY -1, 300 frames -> x 375, y 0
6. "down clamps": dirX 0, dirY 1, 300 frames -> x 375, y 550
7. "diagonal 1s": dirX 1, dirY 1, 60 frames -> x 375 + 300/math.sqrt(2), y 275 + 300/math.sqrt(2)
8. "readInput left+right": readInput with a fake isDown that returns true for "left" and "right" only -> dirX 0, dirY 0
9. "readInput up": fake isDown returning true only for "up" -> dirX 0, dirY -1
Then print "SELFTEST <passed>/<total>" and call `love.event.quit(0)` if all passed, otherwise `love.event.quit(1)`.

Output only the result, with no explanation.
