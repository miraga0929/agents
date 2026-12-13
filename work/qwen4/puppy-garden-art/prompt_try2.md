You are writing `art.lua`, one module of a Love2D 11.5 game called Puppy Garden. Its specification (written in Korean) is below: section 5.1 (shared rules) and the section for this file. Implement it exactly: same names, values, colors, coordinates, drawing order, strings and error messages. Do not add features that are not in the spec, and do not decide anything the spec does not say.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//` or `goto`.
- No global variables: everything is `local` except the returned module table's fields.
- Write only art.lua. Other files are written separately.
- Do not use require. Use only love.graphics.
- Output only the complete Lua code of art.lua, nothing else.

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


---

Your previous answer had these problems: the response was empty. All output was used up by thinking and the length limit was reached before any Lua code was written. Keep your thinking short and write the complete art.lua file as the answer. Output only the Lua code.
