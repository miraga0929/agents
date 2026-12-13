You are writing `world.lua`, one module of a Love2D 11.5 game called Puppy Garden. Its specification (written in Korean) is below: section 5.1 (shared rules) and the section for this file. Implement it exactly: same names, values, colors, coordinates, drawing order, strings and error messages. Do not add features that are not in the spec, and do not decide anything the spec does not say.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//` or `goto`.
- No global variables: everything is `local` except the returned module table's fields.
- Write only world.lua. Other files are written separately.
- Do not use love.*, require or print. Pure Lua logic only. Use math.floor for integer division.
- Output only the complete Lua code of world.lua, nothing else.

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

### 5.4 `world.lua` — 게임 로직 (작업 B)

`love.*`, `require`, `print`를 쓰지 않는다. 숫자와 테이블만 다룬다.

공개 상수 (`world.X`로도 읽을 수 있게 넣는다):

| 이름 | 값 | 뜻 |
|---|---|---|
| `TILE` | 50 | 타일 크기 |
| `COLS` | 16 | 맵 칸 수 |
| `ROWS` | 10 | 맵 줄 수 |
| `SPEED` | 200 | 강아지 초당 이동 픽셀 |
| `FRAME_TIME` | 0.15 | 강아지 걷기 프레임 시간 |
| `CAT_FRAME_TIME` | 0.3 | 고양이 꼬리 프레임 시간 |
| `MAX_HEARTS` | 3 | 시작 하트 |
| `INVULN_TIME` | 1.0 | 맞은 뒤 무적 시간(초) |
| `HB_X`, `HB_Y`, `HB_W`, `HB_H` | 8, 12, 34, 34 | 강아지 충돌 상자 (강아지 50×50 상자 기준) |
| `CAT_HB` | 8 | 고양이 충돌 상자: 고양이 상자에서 사방 8 안쪽, 34×34 |

스테이지 정의(`stages.lua`의 한 항목)는 다음 형식이다.
```lua
{ name = "Backyard",
  map = { "16글자 문자열", ... 10줄 },
  cats = { { col = 5, row = 3, axis = "x", range = 4, speed = 90 }, ... },  -- 없으면 {}
  missions = { { kind = "bones" }, ..., { kind = "home" } } }
```

`world.newStage(def)`가 돌려주는 상태 `s`:
```lua
s = {
  name = def.name,
  map = { {"S", ".", ...}, ... },   -- def.map 을 글자 배열로 복사. s.map[r][c]
  startX, startY,                   -- S 칸 왼쪽 위 픽셀
  dog = { x = startX, y = startY, facing = "down", walking = false, animTime = 0, frame = 1 },
  cats = { { x, y, axis, minPos, maxPos, speed, dir = 1, animTime = 0, frame = 1 }, ... },
  bonesTotal,  bonesGot = 0,         -- bonesTotal = 맵의 B 개수
  ballGot = false, flowersStepped = false, hits = 0,
  hearts = MAX_HEARTS, invuln = 0,
  missions = { { kind = "bones", status = "todo" }, ... },  -- def.missions 순서대로
  result = "play",                  -- "play" | "clear" | "fail"
  message = "", messageTime = 0,
}
```
- 고양이 시작 위치는 x = (col-1)*50, y = (row-1)*50 이다.
  - `axis == "x"`이면 minPos = x, maxPos = x + range*50.
  - `axis == "y"`이면 minPos = y, maxPos = y + range*50.
- 미션 처음 상태: `no_flowers`와 `no_hit`은 `"done"`, 나머지는 `"todo"`.

함수 (모두 `world.` 아래에 둔다):

1. `tileAt(s, px, py)` → 글자
   - c = floor(px/50)+1, r = floor(py/50)+1 로 칸을 구해 그 글자를 돌려준다.
   - 맵 밖이면 `"T"`.
2. `isBlocked(ch)` → `ch == "T" or ch == "F"`.
3. `hitsWall(s, x, y)` → boolean
   - 강아지 상자 왼쪽 위가 (x, y)일 때 충돌 상자 네 모서리를 본다.
   - 모서리: (x+8, y+12), (x+8+34-0.01, y+12), (x+8, y+12+34-0.01), (x+8+34-0.01, y+12+34-0.01).
   - 하나라도 `isBlocked(tileAt(...))`이면 true.
4. `moveDog(s, dirX, dirY, dt)`
   - step = SPEED*dt. dirX와 dirY가 둘 다 0이 아니면 step에 `1/math.sqrt(2)`를 곱한다.
   - x축 먼저: dirX ~= 0이면 nx = x + dirX*step을 계산하고, `hitsWall(s, nx, y)`가 false일 때만 x = nx.
   - 다음 y축을 같은 방식으로 한다 (y축 검사에는 바뀐 x를 쓴다).
5. `facingFor(dirX, dirY, current)`
   - dirX < 0 → "left", dirX > 0 → "right".
   - 그렇지 않고 dirY < 0 → "up", dirY > 0 → "down".
   - 둘 다 0이면 current.
6. `updateAnim(d, dirX, dirY, dt)` — `d`는 `s.dog`.
   - `d.facing = facingFor(...)`.
   - 입력이 있으면: walking = true, animTime += dt, frame = floor(animTime/FRAME_TIME) % 2 + 1.
   - 입력이 없으면: walking = false, animTime = 0, frame = 1.
7. `updateCats(s, dt)` — 고양이마다:
   - 위치 `pos`(axis가 x면 cat.x, y면 cat.y)에 `dir*speed*dt`를 더한다.
   - pos ≥ maxPos 이면 pos = maxPos, dir = -1.
   - pos ≤ minPos 이면 pos = minPos, dir = 1.
   - animTime += dt, frame = floor(animTime/CAT_FRAME_TIME) % 2 + 1.
8. `hurt(s)`
   - invuln > 0이면 아무것도 하지 않는다.
   - 아니면 hits += 1, hearts -= 1.
   - 강아지를 (startX, startY)로 옮기고 facing = "down", walking = false, animTime = 0, frame = 1.
   - invuln = INVULN_TIME.
   - hearts ≤ 0이면 result = "fail", message = `"Out of hearts! Press R to retry"`.
9. `updateMissions(s)` — 미션마다 status를 정한다. `home`은 여기서 바꾸지 않는다.
   - bones: bonesGot ≥ bonesTotal 이면 done, 아니면 todo
   - ball: ballGot 이면 done, 아니면 todo
   - no_flowers: flowersStepped 이면 failed, 아니면 done
   - no_hit: hits > 0 이면 failed, 아니면 done
10. `tryFinish(s)` — 강아지가 집 칸에 있을 때 부른다.
    - 먼저 `updateMissions(s)`.
    - `home` 말고 `failed`인 미션이 있으면: result = "fail", message = `"Mission failed! Press R to retry"`.
    - 그렇지 않고 `todo`인 미션이 있으면: message = `"Not yet! Check your missions"`, messageTime = 2.
    - 둘 다 아니면: `home` 미션 status = "done", result = "clear", message = `"Stage clear! Press Enter"`.
11. `checkTile(s)`
    - 강아지 충돌 상자 가운데 (dog.x + 25, dog.y + 29)의 칸 글자를 본다.
    - `B`: bonesGot += 1, 그 칸을 `"."`으로 바꾼다.
    - `O`: ballGot = true, 그 칸을 `"."`으로 바꾼다.
    - `L`: flowersStepped = true.
    - `P`: `hurt(s)`.
    - `H`: `tryFinish(s)`.
12. `checkCats(s)`
    - invuln > 0이면 아무것도 하지 않는다.
    - 강아지 충돌 상자 (dog.x+8, dog.y+12, 34, 34)와 고양이 충돌 상자 (cat.x+8, cat.y+8, 34, 34)가 겹치면 `hurt(s)`를 부르고 멈춘다.
    - 겹침 판정: `a.x < b.x+b.w and b.x < a.x+a.w and a.y < b.y+b.h and b.y < a.y+a.h`.
13. `update(s, dirX, dirY, dt)`
    - result ~= "play"이면 아무것도 하지 않는다.
    - 그렇지 않으면 순서대로:
      1. invuln = max(0, invuln - dt), messageTime = max(0, messageTime - dt)
      2. moveDog
      3. updateAnim(s.dog, ...)
      4. updateCats
      5. checkTile
      6. result == "play"이면 checkCats
      7. updateMissions
14. `missionText(s, m)` → 문자열
    - bones: `string.format("Collect bones %d/%d", s.bonesGot, s.bonesTotal)`
    - ball: `"Find the ball"`
    - no_flowers: `"Don't step on flowers"`
    - no_hit: `"Don't get hurt"`
    - home: `"Go home"`
15. `validateStage(def)` → `true` 또는 `false, "이유"`. 아래를 차례로 검사하고, 처음 걸린 것을 이유로 돌려준다.
    1. map이 10줄이고 줄마다 16글자다. 5.1 표 밖의 글자가 없다.
    2. `S`가 정확히 1개, `H`가 정확히 1개 있다.
    3. missions가 1개 이상이다. 마지막은 `home`이고, `home`은 하나뿐이다. kind는 5가지 중 하나이고 겹치지 않는다.
    4. `bones` 미션이 있으면 `B`가 1개 이상이다. 없으면 `B`가 0개다.
    5. `ball` 미션이 있으면 `O`가 정확히 1개다. 없으면 0개다.
    6. 고양이마다:
       - axis는 "x" 또는 "y", range는 1~6 정수, speed는 40~150이다.
       - 시작 칸부터 range칸 끝까지 모두 맵 안이다.
       - 그 칸들 가운데 `T`, `F`, `S`가 없다.
    7. 갈 수 있는지:
       - `S`에서 시작해 상하좌우로 넓이 우선 탐색(BFS)을 한다.
       - 지나갈 수 있는 칸은 `T`, `F`, `P`를 뺀 칸이다. `no_flowers` 미션이 있으면 `L`도 뺀다.
       - 모든 `B`, `O`, `H`에 닿아야 한다.

