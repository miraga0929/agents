You are writing `main.lua` for a Love2D 11.5 game. The specification for main.lua (sections 5.1 to 5.5, written in Korean) is below. Implement it exactly: same names, values, behaviour, output text. Do not add features that are not in the spec.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//` or `goto`. The only `require` allowed is `local dog = require("dog")`.
- `conf.lua` and `dog.lua` are written separately; do not write them. Use dog.draw exactly as described in 5.1.
- Output only the complete Lua code of main.lua, nothing else.
## 5. 상세 사양

5.1~5.5 는 `main.lua`, 5.6 은 `dog.lua` 사양이다. 두 파일은 서로 다른 작업으로 따로 만든다. 각 부분은 그 부분만 읽어도 구현할 수 있게 적었다.

### 5.1 `main.lua` 상수

파일 맨 위에 `local` 로 둔다.

| 이름 | 값 | 뜻 |
|---|---|---|
| `WINDOW_W` | 800 | 화면 너비 |
| `WINDOW_H` | 600 | 화면 높이 |
| `SIZE` | 50 | 강아지 상자 한 변 |
| `SPEED` | 300 | 초당 이동 픽셀 |
| `FRAME_TIME` | 0.15 | 걷기 다리 프레임 하나의 시간(초) |

상수 바로 다음 줄: `local dog = require("dog")` — `dog.lua` 는 따로 만들어진다. `main.lua` 를 쓰는 작업에서는 `dog.lua` 를 쓰지 않는다. `dog` 모듈의 인터페이스:
- `dog.draw(x, y, facing, frame)` — 강아지를 50×50 상자(왼쪽 위 x, y) 안에 그린다. `facing` 은 `"up"`, `"down"`, `"left"`, `"right"` 중 하나, `frame` 은 1 또는 2. 그 밖의 값이면 `error` 를 낸다. 그린 뒤 색을 흰색 (1, 1, 1, 1) 으로 돌려놓는다.

### 5.2 `main.lua` 상태

```lua
local player = { x = 375, y = 275, facing = "down", walking = false, animTime = 0, frame = 1 }
```
- `x, y`: 상자 왼쪽 위 (실수 허용)
- `facing`: `"up"` / `"down"` / `"left"` / `"right"`
- `walking`: 이번 프레임에 방향 입력이 있었는지
- `animTime`: 걷기 시작 후 누적 시간(초)
- `frame`: 1 또는 2

### 5.3 `main.lua` 함수

모두 사용 전에 `local function` 으로 정의한다.

1. `readInput(isDown)` — v1 과 같음
   - 입력: 키 이름(`"left"`, `"right"`, `"up"`, `"down"`)을 받아 true/false 를 돌려주는 함수
   - 출력: `dirX, dirY` (각각 -1, 0, 1). left 만 → -1, right 만 → +1, 둘 다·둘 다 아님 → 0. up 만 → dirY -1, down 만 → +1, 둘 다·둘 다 아님 → 0.
2. `updatePlayer(p, dirX, dirY, dt)` — v1 과 같음
   - `SPEED * dt` 만큼 이동. dirX 와 dirY 가 둘 다 0 이 아니면 둘 다 `1 / math.sqrt(2)` 를 곱함. 이동 후 `p.x` 를 0 ~ `WINDOW_W - SIZE`, `p.y` 를 0 ~ `WINDOW_H - SIZE` 로 자름. `p.x`, `p.y` 만 바꾼다.
3. `facingFor(dirX, dirY, current)` → 문자열
   - dirX < 0 → `"left"`, dirX > 0 → `"right"` (dirY 와 상관없이 좌우 우선)
   - dirX == 0 이고 dirY < 0 → `"up"`, dirY > 0 → `"down"`
   - 둘 다 0 → `current` 그대로
4. `updateAnim(p, dirX, dirY, dt)` → 반환 없음, `p` 를 직접 고침
   ```
   p.facing = facingFor(dirX, dirY, p.facing)
   만약 dirX ~= 0 또는 dirY ~= 0:
       p.walking = true
       p.animTime = p.animTime + dt
       p.frame = math.floor(p.animTime / FRAME_TIME) % 2 + 1
   아니면:
       p.walking = false
       p.animTime = 0
       p.frame = 1
   ```
5. `runSelfTest()` — 5.5

### 5.4 `main.lua` 엔진 콜백

- `love.load(args)`: `args` 에 `"--selftest"` 가 있으면 `runSelfTest()` 를 부르고 돌아간다. 없으면 아무것도 하지 않는다.
- `love.update(dt)`: 순서대로
  1. `local dx, dy = readInput(love.keyboard.isDown)`
  2. `updatePlayer(player, dx, dy, dt)`
  3. `updateAnim(player, dx, dy, dt)`
- `love.draw()`:
  1. `love.graphics.clear(0.1, 0.1, 0.15)`
  2. `dog.draw(player.x, player.y, player.facing, player.frame)`
  3. `love.graphics.setColor(1, 1, 1)` 후 글자 두 줄:
     - (10, 10): `string.format("x=%d y=%d facing=%s", math.floor(player.x + 0.5), math.floor(player.y + 0.5), player.facing)` — 시작 화면에서 `x=375 y=275 facing=down`
     - (10, 30): 정확히 `Arrow keys: move   Esc: quit` (move 와 Esc 사이 공백 3칸). 다른 키(WASD 등)를 적지 않는다.
- `love.keypressed(key)`: `key == "escape"` 면 `love.event.quit()`.

### 5.5 `main.lua` 자체 시험 (`--selftest`)

`runSelfTest()`:
- 사례마다 한 줄: `PASS <이름>` 또는 `FAIL <이름> got <실제 값>`
- 숫자 비교 허용 오차 0.01
- 마지막에 `SELFTEST <통과 수>/<전체 수>` 출력, 모두 통과면 `love.event.quit(0)`, 아니면 `love.event.quit(1)`
- 전역 `player` 를 쓰지 않는다. 이동 사례(1~7)는 새 테이블 `{ x = 375, y = 275 }` 에 `updatePlayer` 를 `dt = 1/60` 으로 정해진 프레임 수만큼. 애니메이션 사례(14~15)는 새 테이블 `{ x = 375, y = 275, facing = "down", walking = false, animTime = 0, frame = 1 }`.

| # | 이름 | 내용 | 기대값 |
|---|---|---|---|
| 1 | `no input` | 이동 (0, 0), 60프레임 | x 375, y 275 |
| 2 | `right 1s` | 이동 (1, 0), 60프레임 | x 675, y 275 |
| 3 | `left clamps` | 이동 (-1, 0), 300프레임 | x 0, y 275 |
| 4 | `right clamps` | 이동 (1, 0), 300프레임 | x 750, y 275 |
| 5 | `up clamps` | 이동 (0, -1), 300프레임 | x 375, y 0 |
| 6 | `down clamps` | 이동 (0, 1), 300프레임 | x 375, y 550 |
| 7 | `diagonal 1s` | 이동 (1, 1), 60프레임 | x 375 + 300/√2, y 275 + 300/√2 |
| 8 | `readInput left+right` | left, right 가 눌린 가짜 isDown | dirX 0, dirY 0 |
| 9 | `readInput up` | up 만 눌린 가짜 isDown | dirX 0, dirY -1 |
| 10 | `facing right` | `facingFor(1, 0, "down")` | `"right"` |
| 11 | `facing diagonal` | `facingFor(-1, 1, "up")` | `"left"` |
| 12 | `facing up` | `facingFor(0, -1, "left")` | `"up"` |
| 13 | `facing keep` | `facingFor(0, 0, "left")` | `"left"` |
| 14 | `anim walk` | 새 테이블에 `updateAnim(p, 1, 0, 0.1)` → 이 시점 frame 1 확인, 다시 `updateAnim(p, 1, 0, 0.1)` | 첫 호출 뒤 frame 1, 두 번째 호출 뒤 frame 2, walking true, facing `"right"` |
| 15 | `anim stop` | 14 와 같은 테이블에 이어서 `updateAnim(p, 0, 0, 0.1)` | walking false, frame 1, animTime 0, facing `"right"` |
| 16 | `dog draws all poses` | facing 4개 × frame 1, 2 로 `pcall(dog.draw, 100, 100, facing, frame)` 8번, 그 뒤 `love.graphics.getColor()` | 8번 모두 성공, 색 (1, 1, 1, 1) |
| 17 | `dog rejects bad facing` | `pcall(dog.draw, 0, 0, "north", 1)` | 실패(false) |

전체 17개 → `SELFTEST 17/17`.
