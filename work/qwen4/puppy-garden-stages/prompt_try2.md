You are writing `stages.lua`, one module of a Love2D 11.5 game called Puppy Garden. Its specification (written in Korean) is below: section 5.1 (shared rules) and the section for this file. Implement it exactly: same names, values, colors, coordinates, drawing order, strings and error messages. Do not add features that are not in the spec, and do not decide anything the spec does not say.

Rules:
- Love2D 11.5 runs LuaJIT: code must be Lua 5.1 compatible. Do not use `//` or `goto`.
- No global variables: everything is `local` except the returned module table's fields.
- Write only stages.lua. Other files are written separately.
- This is a data file: return one table literal. No functions, no require. Design the three maps yourself within the rules (this is the creative part). Check every map row is exactly 16 characters and that the required paths exist before answering.
- Output only the complete Lua code of stages.lua, nothing else.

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

스테이지 정의(`stages.lua`의 한 항목)는 다음 형식이다.
```lua
{ name = "Backyard",
  map = { "16글자 문자열", ... 10줄 },
  cats = { { col = 5, row = 3, axis = "x", range = 4, speed = 90 }, ... },  -- 없으면 {}
  missions = { { kind = "bones" }, ..., { kind = "home" } } }
```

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



## Your previous answer had these problems:
- FAIL stage 2 L count got 18

Here is the previous stages.lua. Fix only what is needed to pass every check and output the complete corrected file.

return {
  {
    name = "Backyard",
    map = {
      "S....T....T.....",
      ".F..F....F..F...",
      "................",
      "..T.BB..........",
      "......H.........",
      ".....T..........",
      "................",
      "..T.B.......T...",
      "................",
      "T..............T",
    },
    cats = {},
    missions = {
      { kind = "bones" },
      { kind = "home" },
    },
  },
  {
    name = "Flower Park",
    map = {
      "LLL...LLL...LLL.",
      "...B....B.P.....",
      "..T..FFFF..T....",
      ".............O..",
      "S..............H",
      "................",
      "....T..FFFF..T..",
      ".....B....B..P..",
      "LLL...LLL...LLL.",
      "................",
    },
    cats = {
      { col = 2, row = 6, axis = "x", range = 4, speed = 90 },
    },
    missions = {
      { kind = "bones" },
      { kind = "ball" },
      { kind = "no_flowers" },
      { kind = "home" },
    },
  },
  {
    name = "Busy Garden",
    map = {
      "S.....T....T..L.",
      ".F.F.F..F.F.F...",
      ".......O........",
      "...P...BB...P...",
      ".......T........",
      "..T....FF....T..",
      "..B.........B...",
      "...P...B....P...",
      "L.......L.......",
      ".L...T....T....H",
    },
    cats = {
      { col = 2, row = 3, axis = "x", range = 5, speed = 100 },
      { col = 5, row = 7, axis = "x", range = 6, speed = 120 },
      { col = 10, row = 9, axis = "x", range = 4, speed = 90 },
    },
    missions = {
      { kind = "bones" },
      { kind = "ball" },
      { kind = "no_hit" },
      { kind = "home" },
    },
  },
}
