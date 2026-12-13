You are writing `dog.lua`, a drawing module for a Love2D 11.5 game. Its specification (written in Korean) is below. Implement it exactly: same names, colors, coordinates, drawing order, error messages. Do not add anything that is not in the spec.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//`, `goto` or `require`.
- No global variables: everything is `local` except the returned module table's fields.
- Write only dog.lua (main.lua is written separately).
- Output only the complete Lua code of dog.lua, nothing else.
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
