# hello-square (Love2D) — 기획서 v2: 강아지

- 상태: 구현 중 — 자동 검증(7절 1~6) 통과, 사용자 확인(7~9) 대기. (승인: 2026-12-06, 사용자가 요청 때 "기획서부터 구현까지" 진행을 미리 승인)
- 작성: Claude, 2026-12-06
- 위치: `games\hello-square-love2d\`
- 이전 판: [game_plan_v1.md](game_plan_v1.md) (사각형). v1 의 자동 검증(1~4)은 통과, 사용자 확인(5~7)은 기록되지 않은 채 v2 로 넘어감.

## 1. 개요

- **한 줄 설명**: 화살표 키로 강아지를 움직이고, 강아지가 움직이는 방향을 바라보며 걷는 샘플 게임.
- **목적**: 오케스트레이션 흐름을 한 단계 넓혀 확인한다.
  - 파일 두 개를 Qwen4 두 작업으로 **동시에** 나눠 맡기기 (그림 모듈 `dog.lua`, 게임 로직 `main.lua`)
  - Claude 가 정한 인터페이스(`dog.draw`)로 두 결과를 합치기
  - 그림을 Claude 가 스크린샷으로 확인하기
- **범위**: 코드 도형으로 그린 강아지, 4방향 자세(위·아래·왼쪽·오른쪽), 걸을 때 다리 2프레임 번갈아, 멈추면 서 있는 자세.
- **범위 밖**: 이미지 파일(스프라이트), ComfyUI, 대각선 전용 자세, 소리, 점수, 메뉴, 패키징.

## 2. 게임 규칙과 조작

| 입력 | 동작 |
|---|---|
| ← / → / ↑ / ↓ | 강아지가 그 방향으로 초당 300픽셀 이동하고, 그 방향을 바라본다 |
| 대각선 (예: ↑ + →) | 대각선으로 이동(속도 300 그대로). 바라보는 방향은 **좌우 우선** (↑ + → 이면 오른쪽) |
| 반대 방향 동시 (← + →) | 그 축으로는 움직이지 않음. 다른 축 입력이 없으면 멈춘 것으로 봄 |
| 아무것도 안 누름 | 마지막으로 바라본 방향 그대로 서 있음 (다리 프레임 1) |
| Esc | 게임 종료 |

- 걷는 동안 다리 프레임 1 ↔ 2 를 0.15초마다 바꾼다.
- 강아지는 화면 밖으로 나가지 않는다 (50×50 상자 기준). 승패·점수 없음.

## 3. 화면 구성

- 화면 800 x 600, 창 제목 `hello-square` (`conf.lua` 그대로)
- 배경 어두운 남색 (0.1, 0.1, 0.15)
- 강아지: 50×50 상자 안에 그림. 시작 위치 상자 왼쪽 위 (375, 275), 처음엔 아래(정면)를 봄
- 글자 (흰색): (10, 10) `x=375 y=275 facing=down` 형식, (10, 30) `Arrow keys: move   Esc: quit`

## 4. 기술

- 엔진: Love2D 11.5 (LuaJIT, Lua 5.1 호환). `//`, `goto` 금지. `require` 는 `main.lua` 의 `require("dog")` 하나만 허용, 외부 라이브러리 없음.
- 파일 구조:
  ```
  games/hello-square-love2d/
  ├─ game_plan.md      ← 이 기획서 (v2)
  ├─ game_plan_v1.md   ← v1 기획서
  ├─ conf.lua          ← 창 설정 (Claude, v1 그대로)
  ├─ main.lua          ← 게임 로직 (5.1~5.5)
  ├─ dog.lua           ← 강아지 그리기 모듈 (5.6)
  └─ run.bat           ← 더블클릭 실행용 (Claude)
  ```
- 실행: `run.bat` 더블클릭, 또는 `& "D:\dev\project_agents\bin\love-11.5\love.exe" "D:\dev\project_agents\games\hello-square-love2d"`
- 자체 시험: `lovec.exe <게임폴더> --selftest` 를 20초 시간 제한으로 (game-dev 스킬 4절)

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

### 5.6 `dog.lua` 강아지 그리기 모듈

모듈 형식:
```lua
local dog = {}
-- 색 상수, 그리기 함수들
function dog.draw(x, y, facing, frame) ... end
return dog
```
- 전역 변수를 만들지 않는다. `require` 를 쓰지 않는다. `love.graphics` 만 쓴다.

색 (`local`):

| 이름 | 값 | 쓰는 곳 |
|---|---|---|
| `FUR` | (0.85, 0.6, 0.35) | 몸, 머리, 다리 |
| `DARK` | (0.55, 0.35, 0.2) | 귀, 꼬리 |
| `LIGHT` | (0.95, 0.85, 0.7) | 주둥이 |
| `BLACK` | (0.1, 0.1, 0.1) | 눈, 코 |

좌표는 모두 **50×50 상자 안의 좌표**(왼쪽 위 0, 0)다. `ellipse(cx, cy, rx, ry)` 와 `circle(cx, cy, r)` 은 `"fill"` 로, 사각형은 `rectangle("fill", x, y, w, h)` 로 그린다. 표의 순서대로 그린다 (뒤에 그린 것이 위에 보임).

**옆모습 `drawSide(frame)`** — 오른쪽을 보는 모습

| 순서 | 부분 | 색 | 도형 |
|---|---|---|---|
| 1 | 꼬리 | DARK | `setLineWidth(3)` 후 `line(6, 26, 1, 16)` |
| 2 | 다리 4개 | FUR | 사각형 폭 4, 높이 10, y = 36. x = frame 1 이면 11, 17, 27, 33 / frame 2 이면 9, 19, 25, 35 |
| 3 | 몸 | FUR | ellipse (22, 30, 16, 10) |
| 4 | 머리 | FUR | circle (38, 20, 9) |
| 5 | 주둥이 | LIGHT | ellipse (44, 23, 5, 4) |
| 6 | 귀 | DARK | ellipse (34, 18, 4, 7) |
| 7 | 눈 | BLACK | circle (41, 18, 1.5) |
| 8 | 코 | BLACK | circle (48, 22, 2) |

**앞모습 `drawFront(frame)`** — 아래(화면 쪽)를 보는 모습

| 순서 | 부분 | 색 | 도형 |
|---|---|---|---|
| 1 | 다리 2개 | FUR | 사각형 폭 5, 높이 9. frame 1 이면 (16, 38), (29, 38) / frame 2 이면 (16, 35), (29, 38) (한 발을 든 모습) |
| 2 | 몸 | FUR | ellipse (25, 33, 13, 11) |
| 3 | 귀 2개 | DARK | ellipse (13, 18, 4, 8), ellipse (37, 18, 4, 8) |
| 4 | 머리 | FUR | circle (25, 18, 11) |
| 5 | 주둥이 | LIGHT | ellipse (25, 23, 5, 4) |
| 6 | 눈 2개 | BLACK | circle (21, 16, 1.8), circle (29, 16, 1.8) |
| 7 | 코 | BLACK | circle (25, 21, 2.2) |

**뒷모습 `drawBack(frame)`** — 위(화면 안쪽)를 보는 모습

| 순서 | 부분 | 색 | 도형 |
|---|---|---|---|
| 1 | 다리 2개 | FUR | 앞모습 1번과 같음 (frame 2 는 왼쪽 다리가 (16, 35)) |
| 2 | 몸 | FUR | ellipse (25, 33, 13, 11) |
| 3 | 귀 2개 | DARK | ellipse (13, 18, 4, 8), ellipse (37, 18, 4, 8) |
| 4 | 머리 | FUR | circle (25, 18, 11) (얼굴 없음) |
| 5 | 꼬리 | DARK | ellipse (25, 37, 2.5, 6) |

**`dog.draw(x, y, facing, frame)`**:
1. `facing` 이 `"up"`, `"down"`, `"left"`, `"right"` 가 아니면 `error("unknown facing: " .. tostring(facing))`. `frame` 이 1 또는 2 가 아니면 `error("bad frame: " .. tostring(frame))`. (그리기 전에 검사)
2. `love.graphics.push()`
3. facing 별:
   - `"right"`: `translate(x, y)` → `drawSide(frame)`
   - `"left"`: `translate(x + 50, y)` → `scale(-1, 1)` → `drawSide(frame)` (오른쪽 모습을 좌우로 뒤집음)
   - `"down"`: `translate(x, y)` → `drawFront(frame)`
   - `"up"`: `translate(x, y)` → `drawBack(frame)`
4. `love.graphics.pop()`
5. `love.graphics.setColor(1, 1, 1, 1)`, `love.graphics.setLineWidth(1)`

## 6. 작업 분담

| 순서 | 파일·에셋 | 담당 | 입력 | 비고 |
|---|---|---|---|---|
| 1 | `game_plan.md` (v2) | Claude | — | |
| 2 | 시험 도구: `dog.lua` 대역(stub), `dog.lua` 검사 하네스 | Claude | 5.1 인터페이스, 5.6 | 작업 폴더에만 둠. 게임 파일 아님 |
| 3 | `dog.lua` | `qwen4-local` (작업 A) | 5.6 | 작업 폴더 `work\qwen4\hello-square-dog\`, Claude 하네스로 검사·재시도 |
| 4 | `main.lua` | `qwen4-local` (작업 B) | 5.1~5.5 | 작업 폴더 `work\qwen4\hello-square-main-v2\`, 대역 `dog.lua` 로 자체 시험. **작업 A 와 동시에** |
| 5 | 합치기·검증 | Claude | 7절 1~6 | 통과한 두 파일만 게임 폴더로 |
| 6 | 직접 실행 | 사용자 | 7절 7~9 | |

## 7. 검증 계획과 완료 기준

| # | 항목 | 방법 | 기대 결과 | 결과 |
|---|---|---|---|---|
| 1 | 자체 시험 (합친 게임) | 자동, 게임 폴더에서 진짜 `dog.lua` 로 | `SELFTEST 17/17`, 종료 코드 0, stderr 없음 | 통과 (게임 폴더, 진짜 `dog.lua`) |
| 2 | `dog.lua` 하네스 | 자동 (Claude 하네스) | 8자세 그리기 성공, 잘못된 facing·frame 에 오류, 그린 뒤 색 흰색·선 굵기 1, 전역 변수 없음 | 통과 (`DOGTEST 9/9`, 변환 스택 균형 포함) |
| 3 | 사양 대조 | Claude 코드 읽기 | 5.1~5.6 의 이름·값·순서·좌표·색·글자가 같음 | 통과. 허용한 차이: `dog.lua` 가 `circle` 대신 `ellipse(cx, cy, r, r)` 로 원을 그림(모양 같음), 작은 도형 도우미 함수 추가 |
| 4 | 언어 제약 | Claude 검사 | `//`, `goto` 없음. `require` 는 `main.lua` 의 `require("dog")` 하나 | 통과 |
| 5 | 일반 실행 | 자동, 3초 | 오류 출력 없이 실행 중 | 통과 |
| 6 | 자세 그림 | Claude 가 하네스 스크린샷(8자세, 3배 확대)을 보고 판단 | 강아지로 알아볼 수 있음, 4방향이 구별됨, 왼쪽은 오른쪽의 좌우 반전, frame 1·2 다리가 다름 | 통과 (옆모습: 꼬리·늘어진 귀·주둥이, 앞모습: 얼굴, 뒷모습: 꼬리. 옆은 다리 벌림, 앞·뒤는 한 발 듦) |
| 7 | 화면 | 사용자 | 남색 배경, 가운데 정면 강아지, `x=375 y=275 facing=down` 과 안내 글자 | 미확인 — 사용자 확인 필요 |
| 8 | 조작 | 사용자 | 누르는 방향을 바라보며 이동, 걸을 때 다리가 움직임, 멈추면 서 있음, 대각선은 좌우 자세, 가장자리에서 멈춤 | 미확인 — 사용자 확인 필요 |
| 9 | 종료 | 사용자 | Esc 로 닫힘 | 미확인 — 사용자 확인 필요 |

완료 = 위 항목이 모두 "통과".

## 8. 진행 순서

1. Qwen4 서버 확인 (`qwen4-35b`, 8080)
2. Claude: 작업 폴더 두 개 준비 (프롬프트는 5절에서 그대로 잘라 만듦, 대역 `dog.lua`, 하네스)
3. `qwen4-local` 작업 A(`dog.lua`)와 B(`main.lua`)를 동시에 맡김. 각자 시험을 돌리고 실패하면 최대 2번 재시도
4. Claude 검증 7절 1~6 → 두 파일을 게임 폴더로 복사 → 7절 결과 기록
5. 사용자 확인 7절 7~9
6. 9절 제작 기록 마무리, 상태를 `검증 완료` 로

## 9. 제작 기록 (어느 모델이 무엇을 만들었나)

| 파일·에셋 | 만든 주체 (모델) | 시도 횟수 | 날짜 | 비고 |
|---|---|---|---|---|
| `game_plan.md` v1, v2 | Claude (Opus 5.5) | 1 | 2026-12-06 | |
| `conf.lua` | Claude (Opus 5.5) | 1 | 2026-12-06 | v1 그대로 |
| `main.lua` v1 | Qwen4-35B-A3B Q4_K_M (`qwen4-local`) | 2 | 2026-12-06 | v1 기획서 9절 참고. 원본 `work\qwen4\hello-square-main\` |
| `main.lua` v2 | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 B), 사람·Claude 수정 없음 | 1 | 2026-12-06 | 75.6s, 84.9 tok/s (작업 A 와 동시 실행). 코드 펜스 줄만 제거. 원본 `work\qwen4\hello-square-main-v2\main_try1.lua` |
| `dog.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 A), 사람·Claude 수정 없음 | 1 | 2026-12-06 | 35.7s, 72.7 tok/s (작업 B 와 동시 실행). 코드 펜스 줄만 제거. 원본 `work\qwen4\hello-square-dog\dog_try1.lua` |
| `run.bat` | Claude (Opus 5.5) | 1 | 2026-12-07 | 사용자 요청. 실행 확인함 |
| 시험 도구 (대역 `dog.lua`, 하네스) | Claude (Opus 5.5) | | 2026-12-06 | 작업 폴더에만 있음 |

## 10. 미정·위험

- 강아지 모양은 좌표표대로 그려도 보기 좋을지 미확인이다. 7절 6에서 스크린샷으로 보고, 어색하면 **좌표표(5.6)를 고치고 변경 이력에 적은 뒤** Qwen4 에게 다시 맡긴다. Claude 가 `dog.lua` 를 직접 고치지 않는다.
- 두 작업을 동시에 돌리면 요청 하나당 속도가 떨어진다 (슬롯 4개 중 2개 사용).
- 하네스 스크린샷은 Love2D 저장 폴더(`%APPDATA%\LOVE\<identity>\`)에 저장된다.

## 11. 변경 이력

| 날짜 | 변경 | 이유 | 승인 |
|---|---|---|---|
| 2026-12-06 | v1 (사각형) — 이력은 [game_plan_v1.md](game_plan_v1.md) 11절 | | 사용자 |
| 2026-12-06 | v2: 사각형 → 코드 도형 강아지, 4방향 자세 + 걷기 2프레임, `dog.lua` 분리 | 사용자 요청. 그리는 방법(코드 도형)·자세 수(4방향+걷기)·진행 방식(중간 승인 없이 구현까지)은 사용자 선택 | 사용자 |
