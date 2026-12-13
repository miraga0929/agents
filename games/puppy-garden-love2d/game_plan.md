# puppy-garden (Love2D) — 기획서

- 상태: 구현 중 — 자동·Claude 검증(7절 1~7) 통과, 사용자 플레이 확인(8~11) 대기. (승인: 2026-12-13)
- 작성: Claude, 2026-12-13
- 위치: `games\puppy-garden-love2d\`
- 바탕: [hello-square-love2d](../hello-square-love2d/game_plan.md) v2 (강아지 `dog.lua`, 이동·걷기 애니메이션)

## 1. 개요

- **한 줄 설명**: 강아지가 정원 3곳을 돌아다닌다. 나무와 울타리는 피해 가고, 고양이와 물웅덩이는 피한다. 스테이지마다 정해진 미션을 모두 끝내고 집에 들어가면 그 스테이지를 깬다.
- **목적**:
  - hello-square 를 넘어 "진짜 게임" 구조를 시험한다: 상태(타이틀·플레이·클리어·실패·엔딩), 타일 맵, 충돌, 아이템, 미션, 스테이지 데이터.
  - 오케스트레이션을 넓힌다: Qwen4 에게 **작업 4개**(그림 `art.lua`, 로직 `world.lua`, 데이터 `stages.lua`, 화면 `main.lua`)를 맡긴다. 앞의 셋은 동시에 돌린다.
  - 시험 코드(`selftest.lua`)는 Claude 가 기획서로 쓰고 Qwen4 결과를 검사한다. 만든 쪽과 검사하는 쪽을 나눈다.
- **범위**:
  - 16×10 타일 맵(타일 50px)과 위쪽 HUD(100px)
  - 막는 타일: 나무, 울타리
  - 피할 것: 물웅덩이(가만히 있음), 고양이(정해진 길을 왔다 갔다 함)
  - 하트 3개
  - 아이템: 뼈다귀, 공
  - 꽃: 밟을 수 있지만 "꽃 밟지 않기" 미션에 걸림
  - 미션 체크리스트: 미션 종류 5가지
  - 스테이지 3개, 시간 제한 없음
  - 타이틀, 스테이지 클리어, 실패, 엔딩 화면
- **범위 밖**: 이미지 파일(모든 그림은 코드 도형으로 그림), 한글 글꼴(게임 안 글자는 영어), 소리, 점수·랭킹, 저장, 게임패드, 메뉴 설정, 패키징, ComfyUI.

## 2. 게임 규칙과 조작

| 입력 | 동작 |
|---|---|
| ← / → / ↑ / ↓ | 강아지 이동, 초당 200픽셀. 대각선도 같은 속도. 바라보는 방향은 hello-square 와 같음 (좌우 우선) |
| Enter | 타이틀 → 1스테이지 시작. 클리어 화면 → 다음 스테이지. 엔딩 → 타이틀 |
| R | 플레이 중이나 실패 화면에서 지금 스테이지를 처음부터 다시 |
| Esc | 게임 종료 |

규칙:
- **나무·울타리**: 지나갈 수 없다. 맵 바깥도 막혀 있다.
- **뼈다귀·공**: 강아지가 그 칸에 들어가면 줍는다. 주운 칸은 잔디가 된다.
- **꽃**: 밟고 지나갈 수 있다. 한 번이라도 밟으면 "꽃 밟지 않기" 미션은 실패한다.
- **물웅덩이·고양이**: 닿으면 하트 1개를 잃는다. 강아지는 시작 칸으로 돌아가고, 1초 동안 무적이 된다(깜빡임). 하트가 0이 되면 스테이지 실패이고, R로 다시 한다.
- **집**: 들어갔을 때 결과가 셋으로 나뉜다.
  - 다른 미션이 모두 끝나 있으면 스테이지 클리어.
  - 아직 안 끝난 미션이 있으면 2초 동안 "Not yet!" 안내가 나오고, 게임은 계속된다.
  - 실패한 미션이 있으면 스테이지 실패.
- 하트는 스테이지마다 3개로 다시 채운다. 3스테이지를 깨면 엔딩이다.

미션 종류:

| 종류 | 화면 글자 | 끝나는 조건 |
|---|---|---|
| `bones` | `Collect bones 2/4` | 맵의 뼈다귀를 모두 주움 |
| `ball` | `Find the ball` | 공을 주움 |
| `no_flowers` | `Don't step on flowers` | 꽃을 밟지 않은 채 끝까지 감 (밟으면 실패) |
| `no_hit` | `Don't get hurt` | 하트를 잃지 않은 채 끝까지 감 (잃으면 실패) |
| `home` | `Go home` | 항상 마지막 미션. 클리어하면 끝남 |

스테이지:

| # | 이름 | 미션 | 특징 |
|---|---|---|---|
| 1 | Backyard | bones(3), home | 고양이 없음. 길 익히기 |
| 2 | Flower Park | bones(4), ball, no_flowers, home | 꽃밭 사이로 돌아가기, 고양이 1마리 |
| 3 | Busy Garden | bones(5), ball, no_hit, home | 고양이 3마리, 물웅덩이 3~5개 |

## 3. 화면 구성

- 화면 800×600, 창 제목 `Puppy Garden`
- 위쪽 0~100px은 HUD다. 갈색 띠 위에 스테이지 이름, 하트, 미션 체크리스트를 둔다.
- 100~600px은 맵이다. 16칸×10줄, 칸마다 50px.
- 잔디는 밝은 초록 두 색을 바둑판처럼 깐다. 나무, 울타리, 물웅덩이, 꽃, 뼈다귀, 공, 집, 고양이는 모두 코드 도형으로 그린다.
- 안내 글자(Not yet!, Stage clear! 등)는 맵 가운데 반투명 검은 상자 안에 쓴다.
- 타이틀: 큰 글자 `Puppy Garden`, 정면 강아지, `Press Enter to start`, 조작 안내.
- 정확한 좌표·색은 5절에 있다.

## 4. 기술

- 엔진: Love2D 11.5. LuaJIT이라 Lua 5.1과 호환되게 쓴다. `//`와 `goto`는 쓰지 않는다. 외부 라이브러리는 없다.
- 파일 구조:
  ```
  games/puppy-garden-love2d/
  ├─ game_plan.md   ← 이 기획서
  ├─ conf.lua       ← 창 설정 (Claude)
  ├─ run.bat        ← 더블클릭 실행 (Claude)
  ├─ dog.lua        ← hello-square 에서 그대로 복사 (Qwen4 가 만든 것, 고치지 않음)
  ├─ art.lua        ← 타일·고양이·HUD 아이콘 그리기 (작업 A, 5.3)
  ├─ world.lua      ← 게임 로직, love.* 를 쓰지 않음 (작업 B, 5.4)
  ├─ stages.lua     ← 스테이지 3개 데이터 (작업 C, 5.5)
  ├─ main.lua       ← 상태·입력·그리기 (작업 D, 5.6)
  └─ selftest.lua   ← 자체 시험 (Claude, 5.7)
  ```
- 실행: `run.bat`
- 자체 시험: `lovec.exe <게임폴더> --selftest`, 20초 시간 제한 (game-dev 스킬 4절)

## 5. 상세 사양

모든 작업은 **5.1 공통 약속**과 자기 절을 함께 받는다. 다른 모듈은 아래에 적은 인터페이스로만 쓴다.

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

### 5.2 `conf.lua`, `run.bat`, `dog.lua` (Claude)

- `conf.lua`는 hello-square 와 같다. 다른 점은 `t.identity = "puppy-garden"`, `t.window.title = "Puppy Garden"` 두 가지다.
- `run.bat`은 hello-square 것을 그대로 쓰고, 주석의 게임 이름만 바꾼다.
- `dog.lua`는 hello-square 것을 그대로 복사한다.

### 5.3 `art.lua` — 그리기 모듈 (작업 A)

`love.graphics`만 쓴다. `require`는 쓰지 않는다. 공개 함수 4개가 있다. 각 함수는 다음 순서를 따른다.
1. 인자를 검사한다.
2. `love.graphics.push()` → `translate(x, y)` → 그린다 → `pop()`.
3. 끝에 `setColor(1, 1, 1, 1)`, `setLineWidth(1)`로 돌려놓는다.

좌표는 모두 상자 안 좌표다. 도형 그리는 법:
- `ellipse(cx, cy, rx, ry)`, `circle(cx, cy, r)`, `rectangle(x, y, w, h)`, `polygon(...)`은 `"fill"`로 그린다.
- 선(`line`)은 `setLineWidth`를 정한 다음 그린다.
- 표의 순서대로 그린다.

색 (`local`):

| 이름 | 값 | 이름 | 값 |
|---|---|---|---|
| `GRASS1` | (0.45, 0.75, 0.35) | `GRASS2` | (0.41, 0.70, 0.32) |
| `TRUNK` | (0.45, 0.30, 0.15) | `LEAF` | (0.20, 0.55, 0.25) |
| `LEAF_LIGHT` | (0.30, 0.66, 0.30) | `FENCE` | (0.85, 0.68, 0.45) |
| `FENCE_DARK` | (0.62, 0.46, 0.30) | `WATER` | (0.35, 0.55, 0.85) |
| `WATER_LIGHT` | (0.65, 0.82, 1.00) | `STEM` | (0.20, 0.50, 0.20) |
| `PETAL` | (1.00, 0.55, 0.72) | `PETAL_CENTER` | (1.00, 0.90, 0.30) |
| `BONE` | (0.97, 0.95, 0.88) | `BALL` | (0.95, 0.30, 0.30) |
| `WHITE` | (1, 1, 1) | `WALL` | (0.95, 0.85, 0.60) |
| `ROOF` | (0.80, 0.30, 0.25) | `DOOR` | (0.50, 0.30, 0.20) |
| `CAT` | (0.55, 0.55, 0.60) | `CAT_DARK` | (0.35, 0.35, 0.40) |
| `CAT_EYE` | (0.90, 0.85, 0.20) | `HEART` | (0.95, 0.25, 0.35) |
| `HEART_EMPTY` | (0.40, 0.40, 0.45) | `CHECK_OK` | (0.30, 0.90, 0.40) |
| `CHECK_BAD` | (0.95, 0.30, 0.30) | | |

**`art.drawTile(ch, x, y, c, r)`**: 50×50 칸을 그린다.
- `ch`가 `. S T F P L B O H` 중 하나가 아니면 `error("unknown tile: " .. tostring(ch))`.
- 먼저 잔디를 깐다. `(c + r) % 2 == 0`이면 `GRASS1`, 아니면 `GRASS2`로 `rectangle(0, 0, 50, 50)`.
- 그 위에 글자별로 그린다. `.`과 `S`는 잔디만 그린다.

| 글자 | 순서대로 (색: 도형) |
|---|---|
| `T` 나무 | TRUNK: rectangle(21, 30, 8, 16) → LEAF: circle(25, 22, 16) → LEAF_LIGHT: circle(19, 17, 6) |
| `F` 울타리 | FENCE_DARK: rectangle(0, 18, 50, 5), rectangle(0, 32, 50, 5) → FENCE: rectangle(5, 10, 7, 34), rectangle(38, 10, 7, 34) |
| `P` 물웅덩이 | WATER: ellipse(25, 27, 21, 14) → WATER_LIGHT: ellipse(18, 23, 6, 3) |
| `L` 꽃 | STEM: setLineWidth(2), line(25, 28, 25, 46) → PETAL: circle 반지름 5 를 (25, 16), (33, 22), (30, 31), (20, 31), (17, 22) 에 → PETAL_CENTER: circle(25, 24, 4) |
| `B` 뼈다귀 | BONE: rectangle(15, 22, 20, 6) → circle 반지름 4 를 (15, 22), (15, 28), (35, 22), (35, 28) 에 |
| `O` 공 | BALL: circle(25, 25, 11) → WHITE: rectangle(15, 23, 20, 4) |
| `H` 집 | WALL: rectangle(8, 22, 34, 26) → ROOF: polygon(4, 24, 25, 6, 46, 24) → DOOR: rectangle(20, 32, 10, 16) |

**`art.drawCat(x, y, frame)`**: 50×50 상자에 정면을 보는 고양이를 그린다. `frame`이 1 또는 2가 아니면 `error("bad frame: " .. tostring(frame))`.

| 순서 | 색: 도형 |
|---|---|
| 1 꼬리 | CAT_DARK: setLineWidth(3), frame 1 이면 line(36, 36, 46, 22), frame 2 이면 line(36, 36, 47, 32) |
| 2 몸 | CAT: ellipse(25, 33, 13, 10) |
| 3 귀 | CAT_DARK: polygon(15, 16, 17, 4, 24, 11), polygon(35, 16, 33, 4, 26, 11) |
| 4 머리 | CAT: circle(25, 20, 10) |
| 5 눈 | CAT_EYE: circle(21, 19, 2), circle(29, 19, 2) |

**`art.drawHeart(x, y, filled)`**: 20×20 상자에 그린다. `filled`가 true면 HEART, 아니면 HEART_EMPTY다. circle(6, 7, 5), circle(14, 7, 5), polygon(1, 9, 19, 9, 10, 18).

**`art.drawCheck(x, y, status)`**: 16×16 상자에 그린다. `status`가 `"todo"`/`"done"`/`"failed"`가 아니면 `error("bad status: " .. tostring(status))`.
- 먼저 WHITE, setLineWidth(2), `rectangle("line", 0, 0, 16, 16)`.
- `"done"`: CHECK_OK, `line(3, 8, 7, 12, 13, 3)`.
- `"failed"`: CHECK_BAD, `line(3, 3, 13, 13)`, `line(13, 3, 3, 13)`.
- `"todo"`: 테두리만 그린다.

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

### 5.5 `stages.lua` — 스테이지 데이터 (작업 C)

- `return { 스테이지1, 스테이지2, 스테이지3 }` 형식의 Lua 파일 하나다. 함수나 `require`는 쓰지 않는다.
- 항목 형식은 5.4의 "스테이지 정의"와 같다. map은 10줄, 줄마다 정확히 16글자이고, 5.1 타일 글자만 쓴다.
- 공통 조건:
  - `S`와 `H`는 각각 1개.
  - `S`에서 모든 `B`, `O`, `H`까지 `T`, `F`, `P`를 밟지 않고 상하좌우로 갈 수 있어야 한다. `no_flowers` 미션이 있는 스테이지는 `L`도 밟지 않고 갈 수 있어야 한다.
  - 고양이 경로(시작 칸부터 axis 방향으로 range칸)에는 `T`, `F`, `S`가 없어야 한다.
  - 길을 만들 때 맨 바깥 줄을 비워 둘 필요는 없다 (맵 밖은 이미 막혀 있다).

| # | name | missions (순서대로) | 타일 개수 | cats |
|---|---|---|---|---|
| 1 | `"Backyard"` | bones, home | B 3, T+F 12~20, P 0~2, L 0~4, O 0 | 없음 `{}` |
| 2 | `"Flower Park"` | bones, ball, no_flowers, home | B 4, O 1, L 8~14, T+F 12~22, P 0~2 | 1마리, range 3~5, speed 80~100 |
| 3 | `"Busy Garden"` | bones, ball, no_hit, home | B 5, O 1, P 3~5, T+F 15~25, L 0~6 | 3마리, range 2~6, speed 90~130 |

- 2·3스테이지는 S와 H를 맵 반대편(왼쪽과 오른쪽, 또는 위와 아래)에 둔다.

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

### 5.7 `selftest.lua` — 자체 시험 (Claude)

- `selftest.run()`이 아래 사례를 돌린다.
  - 사례마다 `PASS <이름>` 또는 `FAIL <이름> got <값>`을 출력한다.
  - 마지막 줄은 `SELFTEST <통과>/<전체>`이고, 모두 통과면 `love.event.quit(0)`, 아니면 `love.event.quit(1)`.
- 시험용 맵(`TEST_DEF`)은 selftest.lua 안에 직접 둔다. 숫자 허용 오차는 0.01이다.

| # | 이름 | 확인 내용 |
|---|---|---|
| 1 | `newStage start` | 강아지가 S 칸 픽셀에 있고, 하트 3, result `"play"`, 미션 처음 상태가 맞다 |
| 2 | `move free` | 빈 잔디에서 오른쪽 30프레임(dt 1/60) → x + 100 |
| 3 | `move diagonal` | 대각선 30프레임 → x, y 각각 + 100/√2 |
| 4 | `tree blocks` | 오른쪽 나무를 향해 120프레임 → 충돌 상자 오른쪽 끝이 나무 왼쪽을 넘지 않는다 |
| 5 | `map edge blocks` | 왼쪽 위 칸에서 왼쪽·위로 60프레임 → 충돌 상자가 0 아래로 가지 않는다 |
| 6 | `bone pickup` | 뼈 칸으로 가면 bonesGot 1, 그 칸이 `.` |
| 7 | `ball pickup` | ballGot true, 그 칸이 `.` |
| 8 | `flower step` | flowersStepped true, `no_flowers` 상태 `failed` |
| 9 | `puddle hurts` | hearts 2, hits 1, 시작 칸으로 돌아감, invuln 1 |
| 10 | `invuln protects` | 무적 중 `hurt` → hearts 그대로 |
| 11 | `cat bounces` | 고양이 range 2, speed 100, 1.5초 → maxPos에서 돌아와 dir -1, 위치 maxPos - 50 |
| 12 | `cat hurts` | 고양이와 겹치면 hearts -1 |
| 13 | `out of hearts` | `hurt` 3번(사이에 invuln 0) → result `"fail"`, 메시지 `Out of hearts! Press R to retry` |
| 14 | `home not yet` | 미션이 남은 채 집 → result `"play"`, 메시지 `Not yet! Check your missions`, messageTime 2 |
| 15 | `home clear` | 미션을 다 하고 집 → result `"clear"`, home `done` |
| 16 | `home failed` | 꽃을 밟은 채 집 → result `"fail"`, 메시지 `Mission failed! Press R to retry` |
| 17 | `mission text` | `Collect bones 1/2` 등 다섯 글자가 맞다 |
| 18 | `stages valid` | `stages.lua`가 3개이고, 각각 `validateStage` → true, 5.5 표의 이름·미션 순서·B/O 개수·고양이 수가 맞다 |
| 19 | `validate rejects` | 15글자 줄, S 2개, home 없음, 닿을 수 없는 뼈 → 모두 false |
| 20 | `art draws` | drawTile 9글자, drawCat 1·2, drawHeart true·false, drawCheck 3상태가 pcall로 성공하고, 끝난 뒤 색이 (1,1,1,1). 잘못된 글자·frame·status는 실패 |

전체 20개 → `SELFTEST 20/20`.

## 6. 작업 분담

| 순서 | 파일·에셋 | 담당 | 입력 | 비고 |
|---|---|---|---|---|
| 1 | `game_plan.md` | Claude | — | |
| 2 | `conf.lua`, `run.bat`, `dog.lua` 복사 | Claude | 5.2 | |
| 3 | `selftest.lua`, `art.lua` 그림 하네스 | Claude | 5.7, 5.3 | 하네스는 작업 폴더에만 둔다 |
| 4 | `art.lua` | `qwen4-local` 작업 A | 5.1, 5.3 | `work\qwen4\puppy-garden-art\`. **A·B·C 동시에** |
| 5 | `world.lua` | `qwen4-local` 작업 B | 5.1, 5.4 | `work\qwen4\puppy-garden-world\`. selftest 1~17, 19로 스스로 검사 |
| 6 | `stages.lua` | `qwen4-local` 작업 C | 5.1, 5.5 | `work\qwen4\puppy-garden-stages\`. B가 끝나면 Claude가 `validateStage`로 검사하고, 실패하면 이유를 붙여 다시 맡긴다 |
| 7 | `main.lua` | `qwen4-local` 작업 D | 5.1, 5.6 | `work\qwen4\puppy-garden-main\`. A·B·C가 통과한 뒤에 맡긴다 |
| 8 | 합치기·검증 | Claude | 7절 1~7 | 통과한 파일만 게임 폴더로 옮긴다 |
| 9 | 직접 플레이 | 사용자 | 7절 8~11 | |

재시도: 작업마다 최대 2번. 그래도 실패하면 Claude가 직접 고치지 않는다. 실패 내용을 기록하고 사용자와 다음 방법을 정한다.

## 7. 검증 계획과 완료 기준

| # | 항목 | 방법 | 기대 결과 | 결과 |
|---|---|---|---|---|
| 1 | 자체 시험 | 자동, 게임 폴더에서 20초 제한 | `SELFTEST 20/20`, 종료 코드 0, stderr 없음 | 통과 (게임 폴더, 2026-12-13) |
| 2 | 사양 대조 | Claude가 코드를 읽음 | 5.3~5.6의 이름·상수·색·좌표·글자·순서가 같다 | 통과. `main.lua` 1차는 `readInput`이 반대 방향 동시 입력을 0으로 만들지 않아 재시도(9절). 허용한 차이: `art.lua`에 쓰지 않는 `TILE` 지역 상수, `world.checkTile`이 맵 밖이면 아무것도 하지 않음 |
| 3 | 언어 제약 | Claude 검사 | `//`, `goto` 없음. 전역 변수 없음. `require`는 main.lua의 다섯 개만 | 통과 (art·world는 하네스로 전역 검사, main·stages는 코드 읽기) |
| 4 | 일반 실행 | 자동, 3초 | 오류 없이 실행 중 | 통과 (`lovec` 3초, 출력 없음. `run.bat`으로도 실행 확인) |
| 5 | 그림 | Claude가 하네스 스크린샷(타일 9개, 고양이 2프레임, 하트, 체크 3개를 확대)을 본다 | 무엇인지 알아볼 수 있다 (나무, 울타리, 물, 꽃, 뼈, 공, 집, 고양이) | 통과. 공은 흰 줄 때문에 "진입 금지" 표지처럼 보이기도 함 |
| 6 | 스테이지 맵 | Claude가 하네스로 스테이지 3개의 시작 화면을 찍어 본다 | 길이 보이고, 난이도가 1 < 2 < 3 으로 올라간다고 판단된다 | 통과 (난이도는 1 < 2 < 3). 다만 1스테이지는 장애물이 드문드문 있어 매우 쉽고, 2스테이지 꽃은 주로 맨 윗줄에 몰려 있어 "꽃 사이로 돌아가기" 느낌이 약하다 → 11번에서 판단 |
| 7 | 화면 흐름 | Claude가 하네스로 타이틀·클리어·실패·엔딩 화면을 찍어 본다 | 5.6의 글자와 배치대로 나온다 | 통과 (타이틀, 1~3스테이지, Not yet, 클리어, 실패, 엔딩 9장. `work\puppy-garden-shots\`) |
| 8 | 플레이 1 | 사용자 | 1스테이지: 나무에 막히고, 뼈 3개를 줍고, 집에 들어가면 클리어 | 미확인 — 사용자 확인 필요 |
| 9 | 플레이 2 | 사용자 | 2스테이지: 꽃을 밟으면 체크가 빨간 X로 바뀌고, 고양이에 닿으면 하트가 줄고 깜빡인다 | 미확인 — 사용자 확인 필요 |
| 10 | 플레이 3 | 사용자 | 3스테이지까지 깨면 엔딩이 나오고 Enter로 타이틀로 돌아간다. R로 다시 하기와 Esc 종료가 된다 | 미확인 — 사용자 확인 필요 |
| 11 | 재미·난이도 | 사용자 | 너무 쉽거나 막히는 곳이 없다 (있으면 `stages.lua`를 다시 맡긴다) | 통과 (2026-12-13 사용자 전달): 아이들 반응이 1차 작품보다 좋았고, 초등학교 1학년 아이가 재미있다고 함. 아쉬운 점은 스테이지가 3개뿐이라는 것 → 다음 버전 후보 |

완료 = 위 항목이 모두 "통과".

## 8. 진행 순서

1. 사용자 승인 → 상태를 `승인됨`으로
2. Claude: conf.lua, run.bat, dog.lua 복사, selftest.lua, 그림 하네스
3. Qwen4 서버 확인 (`qwen4-35b`, 8080). 다른 GPU 스택이 떠 있으면 먼저 묻는다
4. 작업 A·B·C 동시 → Claude 검사 (A: 하네스, B: selftest, C: validateStage)
5. 작업 D → 합치기 → 7절 1~7
6. 사용자 플레이 7절 8~11
7. 9절 제작 기록, 상태 `검증 완료`

## 9. 제작 기록 (어느 모델이 무엇을 만들었나)

| 파일·에셋 | 만든 주체 (모델) | 시도 횟수 | 날짜 | 비고 |
|---|---|---|---|---|
| `game_plan.md` | Claude (Opus 5.5) | 1 | 2026-12-13 | 미션 방식·장애물·규모·이름은 사용자 선택 |
| `dog.lua` | Qwen4-35B-A3B Q4_K_M (hello-square 작업 A) | — | 2026-12-06 | hello-square 에서 복사 |
| `conf.lua`, `run.bat`, `selftest.lua` | Claude (Opus 5.5) | 1 | 2026-12-13 | 작업 폴더 하네스(그림 시트, 스테이지 검사기, 화면 흐름 스크린샷)도 Claude |
| `art.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 A), 사람·Claude 수정 없음 | 2 | 2026-12-13 | 1차: 생각 모드, 16384토큰을 생각에 다 써서 코드 없음(281s). 2차: 상한 32768, 40.4s, 56.7 tok/s. 코드 펜스 줄만 제거. 원본 `work\qwen4\puppy-garden-art\art_try2.lua` |
| `world.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 B), 사람·Claude 수정 없음 | 3 | 2026-12-13 | 1·2차: 생각 모드, 생각이 7.5만~10만 글자로 길어져 상한(24576, 32768)에 걸림, 코드 없음·잘림(각 약 410s). 3차: 생각 끔(`-NoThink`), 54.9s, 92.8 tok/s, 한 번에 통과. 원본 `work\qwen4\puppy-garden-world\world_try3.lua` |
| `stages.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 C), 사람·Claude 수정 없음 | 2 | 2026-12-13 | 생각 모드. 1차: 2스테이지 꽃 18개(허용 8~14) 305s. 2차: 이전 결과와 실패 줄을 주고 고치게 함, 185s, 검사기 44/44. 원본 `work\qwen4\puppy-garden-stages\stages_try2.lua` |
| `main.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, 작업 D), 사람·Claude 수정 없음 | 2 | 2026-12-13 | 생각 끔. 1차: 시험은 통과했으나 사양 대조에서 `readInput` 반대 방향 처리 오류 발견(17.6s). 2차: 17s, 93.5 tok/s. 원본 `work\qwen4\puppy-garden-main\main_try2.lua` |

## 10. 미정·위험

- **작업이 커졌다.** `world.lua`는 함수 15개로, 지금까지 Qwen4에게 맡긴 것 중 가장 크다. 실패하면 `world.lua`를 이동·충돌과 미션·검증 둘로 나눠 다시 맡기는 방안을 사용자와 정한다.
- **스테이지 데이터의 질**: 검사기는 "갈 수 있는지"만 본다. 재미와 난이도는 7절 6(Claude 스크린샷)과 11(사용자)로 판단한다.
- **강아지 크기**: 강아지는 타일과 같은 50px이고, 충돌 상자는 34px이다. 그림이 나무와 살짝 겹쳐 보일 수 있다. 어색하면 기획서를 고친 뒤 다시 맡긴다.
- **글자는 영어**: Love2D 기본 글꼴은 한글이 안 나온다. 한글로 하려면 글꼴 파일(예: 나눔 계열, 라이선스 확인 필요)이 있어야 하니 다음 판에서 정한다.
- **고양이 경로**: 고양이가 꼭 지나야 하는 좁은 길을 막으면 너무 어려울 수 있다. 7절 11에서 확인한다.
- `stages.lua` 검사는 `world.lua`가 있어야 돌릴 수 있다. 작업 C가 먼저 끝나면 B를 기다린다. (실제로는 Claude가 따로 쓴 스테이지 검사기로 C를 먼저 검사했다.)
- **배운 점 (2026-12-13)**: 사양이 단계별로 다 적힌 코드 작업은 Qwen4의 생각 모드를 끄는 편이 낫다. 생각 모드에서는 생각이 끝없이 길어져 토큰 상한에 걸렸고(world 1·2차, art 1차), 생각을 끄면 1분 안에 한 번에 통과했다(world 3차, main). 맵 설계처럼 실제로 궁리가 필요한 일(stages)은 생각 모드로 해냈다.
- 자체 시험이 `main.lua`의 입력 처리를 다루지 않는다. `readInput` 오류는 코드를 읽다 찾았다. 다음 판에서는 `readInput`을 시험할 수 있게 모듈로 빼는 것을 검토한다.

## 11. 변경 이력

| 날짜 | 변경 | 이유 | 승인 |
|---|---|---|---|
| 2026-12-13 | 초안 작성 | 사용자 요청: hello-square 기반, 장애물 + 미션. 선택: 미션 목록 여러 개, 막는 것 + 피할 것, 3스테이지·시간 제한 없음, 이름 `puppy-garden-love2d` | |
| 2026-12-13 | 승인 | 사용자가 "시작해주고 실행 스크립트도 만들어줘"로 구현을 요청 | 사용자 |
