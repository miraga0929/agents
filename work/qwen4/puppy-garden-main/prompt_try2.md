You are writing `main.lua`, the entry file of a Love2D 11.5 game called Puppy Garden. Its specification (written in Korean) is below: section 5.1 (shared rules) and section 5.6 (main.lua). The modules dog, art, world, stages and selftest already exist; use them only through the interfaces described. Implement main.lua exactly: same names, values, colors, coordinates, strings and order. Do not add features that are not in the spec, and do not decide anything the spec does not say.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//` or `goto`.
- No global variables except the love.* callbacks: everything else is `local`, defined before it is used.
- require only "dog", "art", "world", "stages" at the top, and require("selftest") inside love.load for --selftest.
- Output only the complete Lua code of main.lua, nothing else.

Short reference of the module functions main.lua uses:
- dog.draw(x, y, facing, frame)
- art.drawTile(ch, x, y, c, r), art.drawCat(x, y, frame), art.drawHeart(x, y, filled), art.drawCheck(x, y, status)
- world.newStage(def) -> s ; world.update(s, dirX, dirY, dt) ; world.missionText(s, m) -> string
  s fields used: s.name, s.map[r][c], s.cats[i].x/.y/.frame, s.dog.x/.y/.facing/.frame, s.invuln, s.hearts, s.missions[i].status, s.result ("play"|"clear"|"fail"), s.message, s.messageTime
- stages: a list of 3 stage definitions (stages[i])
- require("selftest").run() runs the tests and quits by itself

### 5.1 공통 약속 (모든 작업)

- Lua 5.1(LuaJIT)로 쓴다. `//`와 `goto`는 쓰지 않는다. 전역 변수를 만들지 않는다. 모듈은 `local M = {} ... return M` 형식으로 쓴다.
- 타일 크기 `TILE = 50`. 맵은 `COLS = 16` 칸, `ROWS = 10` 줄이다.
- **맵 좌표**: 맵 왼쪽 위가 (0, 0)이다(픽셀). 칸 (c, r)은 1부터 센다. c는 1~16, r은 1~10이다. 칸 (c, r)의 왼쪽 위 픽셀은 `((c-1)*50, (r-1)*50)`이다. 화면에 그릴 때는 y에 `MAP_Y = 100`을 더한다.
- 타일 글자:

| 글자 | 뜻 | 지나감 | 닿으면 |
|---|---|---|---|
| `.` | 잔디 | O | — |
| `S` | 시작 칸 (잔디로 그림) | O | — |
| `T` | 나무 | X | — |
| `F` | 울타리 | X | — |
| `P` | 물웅덩이 | O | 하트 -1 |
| `L` | 꽃 | O | "꽃 밟음" 표시 |
| `B` | 뼈다귀 | O | 주움 → `.` |
| `O` | 공 | O | 주움 → `.` |
| `H` | 집 | O | 클리어 판정 |

- 미션 상태 문자열: `"todo"`, `"done"`, `"failed"`.
- `dog` 모듈 (이미 있음): `dog.draw(x, y, facing, frame)`. 50×50 상자의 왼쪽 위 (x, y)에 강아지를 그린다. `facing`은 `"up"`/`"down"`/`"left"`/`"right"`, `frame`은 1 또는 2이고, 다른 값이면 `error`를 낸다. 그린 뒤 색은 흰색, 선 굵기는 1로 돌려놓는다.

### 5.6 `main.lua` — 상태·입력·그리기 (작업 D)

맨 위:
```lua
local dog = require("dog")
local art = require("art")
local world = require("world")
local stages = require("stages")
local MAP_Y = 100
```
다른 `require`는 쓰지 않는다. 위 네 모듈의 인터페이스는 5.1, 5.3, 5.4, 5.5에 있다.

상태 (`local`):
- `game = { state = "title", stageIndex = 1, s = nil, time = 0 }`. state는 `"title"` | `"play"` | `"end"`이다.
- `fonts = {}`

함수:
- `startStage(i)`: `game.stageIndex = i`, `game.s = world.newStage(stages[i])`, `game.state = "play"`.
- `readInput(isDown)`: hello-square와 같다. 반대 방향을 같이 누르면 0이 되고, dirX, dirY를 돌려준다.

콜백:
- `love.load(args)`
  - args에 `"--selftest"`가 있으면 `require("selftest").run()`을 부르고 바로 돌아간다. 이 `require`만은 예외로 허용한다.
  - 없으면 `fonts.small = love.graphics.newFont(16)`, `fonts.mid = newFont(22)`, `fonts.big = newFont(48)`.
- `love.update(dt)`
  - `game.time += dt`.
  - state가 `"play"`이면 `local dx, dy = readInput(love.keyboard.isDown)` 다음 `world.update(game.s, dx, dy, dt)`.
- `love.keypressed(key)`
  - `"escape"` → `love.event.quit()`.
  - title에서 `"return"`이나 `"kpenter"` → `startStage(1)`.
  - play에서:
    - `"r"` → `startStage(game.stageIndex)`.
    - result가 `"clear"`이고 `"return"`/`"kpenter"`이면, 다음 스테이지가 있으면 `startStage(game.stageIndex + 1)`, 없으면 `game.state = "end"`.
  - end에서 `"return"`/`"kpenter"` → `game.state = "title"`.
- `love.draw()` — state별로:
  - **title**
    1. `clear(0.45, 0.75, 0.35)`
    2. fonts.big, 흰색, `printf("Puppy Garden", 0, 150, 800, "center")`
    3. `dog.draw(375, 260, "down", math.floor(game.time / 0.4) % 2 + 1)`
    4. fonts.mid, `printf("Press Enter to start", 0, 360, 800, "center")`
    5. fonts.small, `printf("Arrow keys: move   R: retry   Esc: quit", 0, 410, 800, "center")`
  - **play**
    1. `clear(0, 0, 0)`
    2. 맵: 모든 r = 1..10, c = 1..16에 `art.drawTile(s.map[r][c], (c-1)*50, MAP_Y + (r-1)*50, c, r)`.
    3. 고양이마다 `art.drawCat(cat.x, MAP_Y + cat.y, cat.frame)`.
    4. 강아지: `s.invuln > 0`이고 `math.floor(s.invuln / 0.1) % 2 == 1`이면 그리지 않는다(깜빡임). 아니면 `dog.draw(s.dog.x, MAP_Y + s.dog.y, s.dog.facing, s.dog.frame)`.
    5. HUD 띠: 색 (0.30, 0.22, 0.14), `rectangle("fill", 0, 0, 800, 100)`.
    6. 이름: fonts.mid, 흰색, `print(string.format("Stage %d: %s", game.stageIndex, s.name), 10, 8)`.
    7. 하트: i = 1..3에 `art.drawHeart(700 + (i-1)*30, 10, i <= s.hearts)`.
    8. 미션: i번째 미션 m에 대해
       - 좌표: mx = 10 + ((i-1) % 2) * 390, my = 42 + math.floor((i-1) / 2) * 20.
       - `art.drawCheck(mx, my, m.status)`
       - fonts.small, 흰색, `print(world.missionText(s, m), mx + 24, my - 1)`
    9. 안내: `s.result ~= "play"`이거나 `s.messageTime > 0`이면
       - 색 (0, 0, 0, 0.65), `rectangle("fill", 150, 320, 500, 60)`
       - 흰색, fonts.mid, `printf(s.message, 150, 337, 500, "center")`
  - **end**
    1. `clear(0.45, 0.75, 0.35)`
    2. fonts.big, `printf("All clear!", 0, 150, 800, "center")`
    3. `dog.draw(375, 260, "down", math.floor(game.time / 0.2) % 2 + 1)`
    4. fonts.mid, `printf("Good dog! Press Enter", 0, 360, 800, "center")`
  - 마지막에 `setColor(1, 1, 1, 1)`.


Your previous answer had these problems:
- readInput is wrong when opposite keys are held. Your code uses `if isDown("left") then dirX = -1 elseif isDown("right") then dirX = 1 end`, so left+right gives -1. The spec (same as hello-square) says: left only -> dirX -1, right only -> +1, both or neither -> 0; up only -> dirY -1, down only -> +1, both or neither -> 0. Example: `local dirX = 0; if isDown("left") then dirX = dirX - 1 end; if isDown("right") then dirX = dirX + 1 end` (same for dirY).
Everything else in your previous main.lua matched the spec; keep it unchanged.