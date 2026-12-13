You are writing `main.lua` for a Love2D 11.5 game. The game plan's detailed specification (section 5, written in Korean) is below. Implement it exactly: same names, values, behaviour, output text. Do not add features that are not in the spec.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//`, `goto`, or `require`.
- `conf.lua` already exists; do not write it.
- Output only the complete Lua code of main.lua, nothing else.
## 5. 상세 사양 (서브에이전트가 그대로 구현할 내용)

`conf.lua` 는 Claude 가 이미 썼다 (창 800x600, 제목, 쓰지 않는 모듈 끄기). 아래는 `main.lua` 사양이다. 모든 이름은 정확히 이대로 쓴다.

### 5.1 상수

파일 맨 위에 `local` 로 둔다.

| 이름 | 값 | 뜻 |
|---|---|---|
| `WINDOW_W` | 800 | 화면 너비 |
| `WINDOW_H` | 600 | 화면 높이 |
| `SIZE` | 50 | 사각형 한 변 |
| `SPEED` | 300 | 초당 이동 픽셀 |

### 5.2 상태·데이터 형식

- `local player = { x = 375, y = 275 }` — 사각형의 왼쪽 위 꼭짓점. 숫자(실수 허용).

### 5.3 함수 (이름, 입력, 출력, 동작)

사용하기 전에 `local function` 으로 정의한다.

1. `readInput(isDown)`
   - 입력: `isDown` — 키 이름(`"left"`, `"right"`, `"up"`, `"down"`)을 받아 true/false 를 돌려주는 함수
   - 출력: `dirX, dirY` (각각 -1, 0, 1 중 하나)
   - 동작: left 만 → dirX -1, right 만 → +1, 둘 다 또는 둘 다 아님 → 0. up 만 → dirY -1, down 만 → +1, 둘 다 또는 둘 다 아님 → 0.
2. `updatePlayer(p, dirX, dirY, dt)`
   - 입력: 테이블 `p`(x, y), 방향, 경과 시간 `dt`(초)
   - 출력: 없음 (`p` 를 직접 고친다)
   - 동작: `SPEED * dt` 만큼 방향대로 옮긴다. dirX 와 dirY 가 둘 다 0 이 아니면 둘 다 `1 / math.sqrt(2)` 를 곱한다. 옮긴 뒤 `p.x` 를 0 ~ `WINDOW_W - SIZE`, `p.y` 를 0 ~ `WINDOW_H - SIZE` 범위로 자른다.
3. `runSelfTest()` — 5.5 참고

### 5.4 엔진 콜백별 동작

- `love.load(args)`: `args` 안에 `"--selftest"` 가 있으면 `runSelfTest()` 를 부른다. 없으면 아무것도 하지 않는다.
- `love.update(dt)`: `local dx, dy = readInput(love.keyboard.isDown)` 다음 `updatePlayer(player, dx, dy, dt)`.
- `love.draw()`: 배경색 (0.1, 0.1, 0.15) → 사각형을 (0.3, 0.8, 1.0) 으로 `player.x, player.y` 에 `SIZE x SIZE` 채워 그림 → 흰색 (1, 1, 1) 으로 글자 두 줄:
  - (10, 10): `string.format("x=%d y=%d", math.floor(player.x + 0.5), math.floor(player.y + 0.5))` — 좌표를 정수로 반올림. 시작 화면에서 `x=375 y=275` 로 보여야 한다.
  - (10, 30): 정확히 `Arrow keys: move   Esc: quit` (move 와 Esc 사이 공백 3칸). 다른 키(WASD 등)를 적지 않는다.
- `love.keypressed(key)`: `key == "escape"` 면 `love.event.quit()`.

### 5.5 자체 시험 (`--selftest`)

`runSelfTest()`:
- 각 사례마다 **새 테이블** `{ x = 375, y = 275 }` 를 만든다 (전역 `player` 를 쓰지 않는다).
- `updatePlayer` 를 `dt = 1/60` 으로 정해진 프레임 수만큼 부른다.
- 숫자 비교 허용 오차 0.01.
- 사례마다 한 줄 출력: `PASS <이름>` 또는 `FAIL <이름> got x=<x> y=<y>` (readInput 사례는 `got dirX=<> dirY=<>`).
- 끝에 `SELFTEST <통과 수>/<전체 수>` 를 출력하고, 모두 통과면 `love.event.quit(0)`, 아니면 `love.event.quit(1)`.

| # | 이름 | 입력 | 프레임 | 기대값 |
|---|---|---|---|---|
| 1 | `no input` | dirX 0, dirY 0 | 60 | x 375, y 275 |
| 2 | `right 1s` | dirX 1, dirY 0 | 60 | x 675, y 275 |
| 3 | `left clamps` | dirX -1, dirY 0 | 300 | x 0, y 275 |
| 4 | `right clamps` | dirX 1, dirY 0 | 300 | x 750, y 275 |
| 5 | `up clamps` | dirX 0, dirY -1 | 300 | x 375, y 0 |
| 6 | `down clamps` | dirX 0, dirY 1 | 300 | x 375, y 550 |
| 7 | `diagonal 1s` | dirX 1, dirY 1 | 60 | x 375 + 300/√2 (≈587.13), y 275 + 300/√2 (≈487.13) |
| 8 | `readInput left+right` | left, right 가 눌린 가짜 `isDown` | — | dirX 0, dirY 0 |
| 9 | `readInput up` | up 만 눌린 가짜 `isDown` | — | dirX 0, dirY -1 |

## Your previous answer had these problems

The self-test passed 9/9, but `love.draw` did not follow the spec:
1. The coordinate text used `string.format("x=%.1f y=%.1f", ...)`, which shows `x=375.0 y=275.0`. It must be rounded to whole numbers exactly as written in 5.4 (`x=375 y=275`).
2. The help text was `Arrows/WASD: move   ESC: quit`. It must be exactly `Arrow keys: move   Esc: quit`. WASD is not supported, so it must not be mentioned.
Keep everything else the same. Output the complete corrected main.lua.
