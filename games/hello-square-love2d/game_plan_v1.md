# hello-square (Love2D) — 기획서

- 상태: 구현 중 — 자동 검증(7절 1~4) 통과, 사용자 확인(5~7) 대기
- 작성: Claude, 2026-12-06
- 위치: `games\hello-square-love2d\`

## 1. 개요

- **한 줄 설명**: 화살표 키로 사각형 하나를 움직이는 샘플 게임.
- **목적**: 게임 개발 환경과 오케스트레이션 흐름이 실제로 돌아가는지 확인한다.
  - 환경: Love2D 11.5 설치·실행
  - 흐름: Claude 기획·설계 → `qwen4-local`(Qwen4-35B-A3B) 구현 → Claude 검증 → 사용자 실행
- **범위**: 창 하나, 사각형 하나, 화살표 이동, 화면 경계, 좌표 표시, Esc 종료, 자동 자체 시험.
- **범위 밖**: 그림(스프라이트), 소리, 점수·승패, 메뉴, 저장, 게임패드, 실행 파일 패키징, ComfyUI 사용.

## 2. 게임 규칙과 조작

| 입력 | 동작 |
|---|---|
| ← / → | 사각형이 왼쪽 / 오른쪽으로 초당 300픽셀 이동 |
| ↑ / ↓ | 사각형이 위 / 아래로 초당 300픽셀 이동 |
| 두 방향 동시 (예: ↑ + →) | 대각선 이동. 대각선 속도도 초당 300픽셀 (빨라지지 않음) |
| 반대 방향 동시 (← + →) | 그 축으로는 움직이지 않음 |
| Esc | 게임 종료 |

- 규칙: 사각형은 화면 밖으로 나가지 않는다 (가장자리에서 멈춤). 승패·점수 없음.

## 3. 화면 구성

- 화면 크기: 800 x 600, 크기 조절 불가, 창 제목 `hello-square`
- 배경: 어두운 남색 (0.1, 0.1, 0.15)
- 사각형: 50 x 50, 하늘색 (0.3, 0.8, 1.0), 시작 위치는 화면 가운데 (왼쪽 위 꼭짓점 375, 275)
- 글자 (흰색):
  - (10, 10): `x=<x> y=<y>` — 사각형 좌표, 정수로 반올림
  - (10, 30): `Arrow keys: move   Esc: quit`

## 4. 기술

- 엔진·버전: Love2D 11.5 (`D:\dev\project_agents\bin\love-11.5\`, 공식 GitHub 릴리스, zip SHA256 `ba6e56be2685e53c817749c4a5007f51137136fe5a3ab64920508babc2e74369`)
- 언어 제약: Love2D 11.5 는 LuaJIT 이므로 Lua 5.1 호환으로 쓴다 (`//` 정수 나눗셈, `goto` 를 쓰지 않음, 외부 라이브러리 없음).
- 파일 구조:
  ```
  games/hello-square-love2d/
  ├─ game_plan.md   ← 이 기획서
  ├─ conf.lua       ← 창 설정
  └─ main.lua       ← 게임 코드 (5절 사양)
  ```
- 실행 방법:
  - 게임: `& "D:\dev\project_agents\bin\love-11.5\love.exe" "D:\dev\project_agents\games\hello-square-love2d"`
  - 자체 시험: `& "D:\dev\project_agents\bin\love-11.5\lovec.exe" "D:\dev\project_agents\games\hello-square-love2d" --selftest; "exit=$LASTEXITCODE"`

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

## 6. 작업 분담

| 순서 | 파일·에셋 | 담당 | 입력(기획서 절) | 비고 |
|---|---|---|---|---|
| 1 | `game_plan.md` | Claude | — | 이 문서 |
| 2 | `conf.lua` | Claude | 3, 4절 | 작성 완료 (기획서보다 먼저 씀, 내용은 3절과 일치) |
| 3 | `main.lua` | `qwen4-local` (Qwen4-35B-A3B) | 5.1~5.5 | 작업 폴더 `work\qwen4\hello-square-main\`, 자체 시험을 직접 돌려 실패하면 최대 2번 재시도 |
| 4 | 검증 | Claude | 7절 1~4 | 통과한 `main.lua` 만 게임 폴더로 옮김 |
| 5 | 직접 실행 | 사용자 | 7절 5~7 | |

## 7. 검증 계획과 완료 기준

| # | 항목 | 방법 | 기대 결과 | 결과 |
|---|---|---|---|---|
| 1 | 자체 시험 | 자동 (Claude 가 메인 세션에서 다시 실행) | 9개 모두 `PASS`, `SELFTEST 9/9`, 종료 코드 0 | 통과 (작업 폴더와 게임 폴더 모두 9/9, exit 0, stderr 없음) |
| 2 | 사양 대조 | Claude 코드 읽기 | 5.1 상수 이름·값, 5.3 함수 이름·인자, 5.4 콜백 동작, 색·글자가 사양과 같음 | 통과 (2차). 1차는 글자 두 줄이 달라 재시도 — 11절 |
| 3 | 언어 제약 | Claude 코드 읽기 | `//`, `goto`, `require` 없음 | 통과 |
| 4 | 일반 실행 | 자동 (Claude 가 `lovec.exe` 로 띄워 3초 뒤 오류 출력 없이 살아 있는지 확인 후 종료) | 오류 창·오류 출력 없음 | 통과 (3초 뒤 실행 중, stdout·stderr 비어 있음) |
| 5 | 화면 | 사용자 | 남색 배경, 가운데 하늘색 사각형, 왼쪽 위에 `x=375 y=275` 와 안내 글자 | 미확인 — 사용자 확인 필요 |
| 6 | 조작 | 사용자 | 화살표 네 방향과 대각선 이동, 가장자리에서 멈춤, 좌표 글자가 바뀜 | 미확인 — 사용자 확인 필요 |
| 7 | 종료 | 사용자 | Esc 로 창이 닫힘 | 미확인 — 사용자 확인 필요 |

완료 = 위 항목이 모두 "통과".

## 8. 진행 순서

1. 사용자 승인 → 상태를 `승인됨` 으로
2. Qwen4 서버 확인 (`qwen4-35b`, 8080)
3. `qwen4-local` 에 5절을 그대로 넘겨 `main.lua` 작성 (작업 폴더에서 자체 시험까지)
4. Claude 검증 (7절 1~4) → 통과하면 게임 폴더로 복사, 7절 결과 칸 기록
5. 사용자 실행 (7절 5~7)
6. 9절 제작 기록 마무리, 상태를 `검증 완료` 로

## 9. 제작 기록 (어느 모델이 무엇을 만들었나)

| 파일·에셋 | 만든 주체 (모델) | 시도 횟수 | 날짜 | 비고 |
|---|---|---|---|---|
| `game_plan.md` | Claude (Opus 5.5) | 1 | 2026-12-06 | |
| `conf.lua` | Claude (Opus 5.5) | 1 | 2026-12-06 | |
| `main.lua` | Qwen4-35B-A3B Q4_K_M (`qwen4-local`, llama.cpp b13026), 사람·Claude 수정 없음 | 2 | 2026-12-06 | 1차: 38.7s, 90.8 tok/s, 자체 시험 9/9 였으나 화면 글자 불일치(기획서 결함). 2차: 29.5s, 93.4 tok/s, 전부 통과. 코드 펜스 줄만 제거. 원본 `work\qwen4\hello-square-main\` (`main_try1.lua`, `main_try2.lua`) |

## 10. 미정·위험

- Qwen4 가 Lua 를 TypeScript 만큼 잘 쓰는지는 미확인 (비교 테스트는 TypeScript 만 함). 자체 시험과 2번 재시도로 대응하고, 그래도 실패하면 실패 내용을 기록하고 사용자와 다음 방법을 정한다 (Claude 가 직접 수정하지 않음 — 시험의 목적이 Qwen4 흐름 확인이므로).
- 화면과 조작감은 Claude 가 볼 수 없다 → 7절 5~7 은 사용자 확인.
- 기획서보다 먼저 Qwen4 에게 맡겼다가 중단한 시도의 결과(`work\qwen4\hello-square\main_try1.lua`)가 있다. 참고용으로만 두고 이번 구현에 쓰지 않는다.

## 11. 변경 이력

| 날짜 | 변경 | 이유 | 승인 |
|---|---|---|---|
| 2026-12-06 | 초안 작성 | | |
| 2026-12-06 | 승인 | | 사용자 |
| 2026-12-06 | 자체 시험은 20초 시간 제한을 두고 실행 (7절 1 방법) | 서브에이전트가 `main.lua` 없이 시험을 돌려 검은 창이 멈춘 채 남음. 모델 실패가 아니라 절차 실수 | Claude (절차만 바꿈, 사양 변경 없음) |
| 2026-12-06 | 5.4 `love.draw` 의 글자 두 줄을 3절을 가리키는 대신 정확한 문자열·형식으로 적음 | 5절만 넘겼더니 Qwen4 가 3절을 못 보고 좌표를 소수 1자리로, 안내를 `Arrows/WASD: move   ESC: quit` 로 씀. 기획서 5절이 혼자 완결되지 않은 Claude 의 기획 실수 | Claude (3절과 같은 내용, 사양 변경 없음) |
