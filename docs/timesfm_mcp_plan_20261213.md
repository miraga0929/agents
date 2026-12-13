# TimesFM MCP 계획 — 2026-12-13

TimesFM-3.0 예측을 MCP 도구로 만들어 **Hermes(Qwen4)와 Claude Code 양쪽에서 같은 서버를 호출**하게 한다.
상태: **Hermes(Qwen4) 연동까지 완료. Claude Code 쪽 호출 시험만 남음** (2026-12-13). 전체 계획은 [plan.md](plan.md), 현재 상태는 [HANDSOFF.md](../HANDSOFF.md) 참고.

## 1. 왜 MCP 인가

원래 계획([plan.md](plan.md) 6번)은 Hermes 스킬(`SKILL.md`)에 "필요하면 `POST http://127.0.0.1:8081/predict` 를 호출하라"고 적는 방식이었다. MCP 로 바꾸면:

| | Hermes 스킬 + HTTP | MCP 도구 |
|---|---|---|
| 호출 방식 | 모델이 터미널·코드 도구로 curl/파이썬을 직접 짠다 | 모델이 이름·인자가 정해진 도구(`forecast` 등)를 부른다 |
| 안정성 | 명령을 잘못 짜면 실패 | 인자 형식이 정해져 있어 실수가 적다 |
| Claude Code | 쓸 수 없음 (별도 작업 필요) | `.mcp.json` 에 등록하면 바로 쓴다 |
| 필요한 것 | Hermes 터미널 도구 | MCP 클라이언트 (Hermes, Claude Code 모두 지원) |

## 2. 현재 상태

- 서버: [services/timesfm_server.py](../services/timesfm_server.py) — FastAPI, 포트 8081, `start-agent.ps1` 이 uvicorn 으로 띄운다 (config `qwen27b-timesfm` 의 `services`).
  - `GET /health` — 모델 로드 여부
  - `POST /predict` — 입력 `context`(숫자 목록, 오래된 값부터), `horizon`(1~512), `return_quantiles`. 출력 `forecast`, `quantiles`
  - 모델은 첫 요청 때 한 번만 올린다 (지연 로딩, 싱글턴).
- Hermes: `config.yaml` 의 `mcp_servers.<이름>` 에 HTTP 주소를 등록하는 방식으로 MCP 를 지원한다 (Hermes 동봉 `unreal-mcp` 스킬에서 확인). 도구는 `mcp_<이름>_*` 로 잡히고, 등록 후 **새 세션**에서 보인다. TimesFM 관련 Hermes 스킬은 없다.
- Claude Code: 프로젝트에 `.mcp.json` 이 없다.
- Python 환경: conda `agents` (Python 3.11). **`mcp` 2.3.0 설치 완료(2026-12-13)**. 설치 전 dry-run 으로 기존 패키지 변경이 없음을 확인했고, `pip check` 이상 없음. mcp 2.x 는 `FastMCP` 가 `MCPServer`(`from mcp.server.mcpserver import MCPServer`)로 이름이 바뀌었다. `streamable_http_app()` 이 있어 FastAPI 에 붙일 수 있다.

## 3. "기존 서버에 MCP 를 붙인다"는 것

여기서 "기존 서버"는 **TimesFM 만 돌리는 서버**(`services\timesfm_server.py`, 포트 8081)다. Qwen4 는 별도 프로그램(`llama-server`, 포트 8080)이고 이번 작업에서 건드리지 않는다. "Qwen4 + TimesFM 환경"은 이 프로그램들을 한 번에 켜고 끄는 config 묶음일 뿐, 한 서버에 같이 들어 있는 것이 아니다.

MCP 는 새 모델이나 새 기능이 아니라 **도구를 부르는 공용 규격(프로토콜)** 이다. 예측 자체는 지금 서버가 이미 한다. 남은 일은 "MCP 규격으로 말하는 입구"를 하나 더 다는 것이다. 이 입구를 어디에 다느냐가 선택지다.

### 안 A — 기존 서버에 붙이기 (추천)

```
                       timesfm_server.py (프로세스 1개, 포트 8081)
                      ┌───────────────────────────────────────────┐
  curl / 스크립트 ───▶ │ POST /predict  (지금 있는 입구)            │
                      │                         ╲                 │
  Hermes (Qwen4) ───▶ │ /mcp  (새 입구)  ──────▶ TimesFM 모델     │
  Claude Code    ───▶ │                         (한 번만 로드)    │
                      └───────────────────────────────────────────┘
```

- 같은 파이썬 파일 안에 MCP 도구 함수 2개를 정의하고, `MCPServer` 가 만든 앱을 FastAPI 의 `/mcp` 경로에 붙인다(mount).
- 도구 함수는 `/predict` 와 같은 `get_forecaster()` 를 부른다. 모델이 메모리에 **한 번만** 올라간다.
- `start-agent.ps1` / `stop-agent.ps1` 은 고칠 필요가 없다. 지금처럼 uvicorn 프로세스 하나를 켜고 끈다.
- 주의: MCP 의 HTTP 방식은 시작·종료 처리(lifespan)가 필요하다. FastAPI 앱의 lifespan 에 MCP 세션 관리자를 연결해야 한다 (구현 때 확인).

### 안 B — MCP 서버를 따로 띄우기

```
  Hermes / Claude ──▶ timesfm_mcp.py (프로세스 2, 포트 8082) ──HTTP──▶ timesfm_server.py (8081) ──▶ 모델
```

- MCP 전용 프로그램이 요청을 받아 다시 8081 `/predict` 로 넘긴다(중계).
- 장점: 기존 서버 파일을 건드리지 않는다.
- 단점: 프로세스와 포트가 하나 늘고, `start-agent.ps1` 이 둘을 순서대로 관리해야 한다. 한 번의 예측에 HTTP 왕복이 두 번이다. 어느 쪽에서 실패했는지 찾기도 번거롭다.

(MCP 의 stdio 방식 — Hermes·Claude 가 각자 프로그램을 직접 띄우는 방식 — 도 있지만, 그러면 클라이언트마다 TimesFM 모델을 따로 올리게 되어 GPU 메모리를 두 배로 쓴다. 제외.)

**추천: 안 A.** 모델 한 번 로드, 프로세스 하나, 실행 스크립트 변경 없음.

## 4. MCP 도구 (2개로 시작 — 사용자 확정)

### `forecast`

| 인자 | 형식 | 설명 |
|---|---|---|
| `values` | 숫자 목록 | 과거 값, 오래된 값부터. 최소 2개 |
| `horizon` | 정수 1~512 | 예측할 스텝 수 |
| `return_quantiles` | 참/거짓, 기본 참 | 분위수 구간도 돌려줄지 |

짧은 수열(수십 개 이하)을 대화 중에 바로 예측할 때 쓴다.

### `forecast_csv`

| 인자 | 형식 | 설명 |
|---|---|---|
| `path` | 파일 경로 | CSV 파일. **허용 폴더 안만** 읽는다 (아래 D4) |
| `column` | 문자열 | 예측할 값이 든 열 이름 |
| `horizon` | 정수 1~512 | 예측할 스텝 수 |
| `last_n` | 정수, 선택 | 마지막 N행만 쓴다 (기본: 전체) |
| `return_quantiles` | 참/거짓, 기본 참 | |

숫자 수십~수백 개를 모델이 대화에 옮겨 적으면 빠뜨리거나 틀리기 쉽다. 그래서 파일 경로만 넘기고 서버가 직접 읽게 한다. 행은 파일에 적힌 순서(오래된 것부터)로 본다. 빈 값이 있으면 오류로 알려준다(임의로 채우지 않는다).

### 돌려주는 값 (두 도구 공통)

- `forecast`: 예측값 목록
- `quantiles`: 분위수 구간 (`return_quantiles` 가 참일 때)
- `input_summary`: 입력 개수, 첫 값, 마지막 값 — 모델과 사람이 "맞는 데이터로 예측했는지" 확인하는 용도

### 이번 범위에서 뺀 것

- 주가를 직접 받아오는 도구: 데이터 출처(어느 API 를 쓸지)를 먼저 정해야 한다.
- 날짜 열 해석, 결측치 보간, 여러 열 동시 예측.

## 5. 연결

- **Hermes**: `%LOCALAPPDATA%\hermes\config.yaml` 에 `mcp_servers.timesfm` (url `http://127.0.0.1:8081/mcp`) 추가. 고치기 전에 백업한다. 도구 이름은 `mcp_timesfm_forecast` 처럼 잡힐 것으로 예상.
- **Claude Code**: 프로젝트 루트 `.mcp.json` 에 같은 주소 등록. 서버가 꺼져 있으면 Claude 쪽에서는 도구가 연결 실패로 보인다.
- **config**: 새 `configs\qwen4-35b-hermes-timesfm.json` — `qwen4-35b-hermes` 에 `qwen27b-timesfm` 의 timesfm 서비스 블록을 더한 구성.

### 모델 조합

| 조합 | 판단 | 이유 |
|---|---|---|
| Qwen4 + TimesFM | 가능 | Qwen4 는 VRAM 약 25G(두 장 합계). TimesFM(약 330M)은 1~2G 면 충분 |
| Qwen3.8-Flash-Next + TimesFM | 권장 안 함 | Flash-Next 가 GPU 두 장과 RAM 63/64G 를 거의 다 쓴다. `qwen-flash` config 가 TimesFM 없는 단독 구성인 이유 |
| Qwen3.8-27B + TimesFM | 가능 | 기존 `qwen27b-timesfm` 구성. MCP 를 붙이면 이 구성에서도 같은 도구를 쓸 수 있다 |

## 6. 작업 순서와 완료 기준

| 단계 | 할 일 | 완료 기준 |
|---|---|---|
| 1 | ✅ conda `agents` 에 `mcp` 설치 | import 성공, `pip check` 이상 없음 |
| 2 | ✅ `timesfm_server.py` 에 도구 2개와 `/mcp` 추가 | `/health`, `/predict` 가 전과 같이 동작. MCP 클라이언트로 도구 목록 2개 확인 |
| 3 | ✅ 도구 단독 시험 | 같은 입력으로 `/predict` 와 `forecast` 결과가 같음. `forecast_csv` 가 허용 폴더 밖 경로를 거부 |
| 4 | ✅ config `qwen4-35b-hermes-timesfm` 추가 | `start-agent.ps1 -Plan` 으로 Qwen4 + TimesFM + Hermes 확인 |
| 5 | ✅ Hermes·Claude 등록 | Hermes 에서 도구가 보임 (✅). Claude Code 는 `.mcp.json` 추가까지 (세션 재시작 후 확인 필요) |
| 6 | 🔶 실제 시험 | Hermes(Qwen4)에게 자연어로 예측을 요청했을 때 도구를 스스로 호출 (✅). Claude 에서도 같은 CSV 로 같은 결과 (⬜) |
| 7 | ✅ 문서 | `local-agent` 스킬(config 표), `plan.md`, `HANDSOFF.md` 갱신 |

### 2~3단계 결과 (2026-12-13)

- 구현: [services/timesfm_server.py](../services/timesfm_server.py)
  - `MCPServer`(mcp 2.3.0)로 도구 `forecast`, `forecast_csv` 를 정의하고, `streamable_http_app()` 을 FastAPI 에 붙였다. `/health`, `/predict` 를 먼저 등록하고 나머지 경로를 MCP 앱으로 보내므로 주소는 정확히 `http://127.0.0.1:8081/mcp` 다.
  - FastAPI lifespan 에서 `mcp.session_manager.run()` 을 연다.
  - REST 와 MCP 가 같은 `run_forecast()` 를 쓰고, 모델 로드와 예측에 잠금을 걸어 동시 요청이 같은 모델을 겹쳐 쓰지 않게 했다.
  - 분위수는 timesfm3 기본값(0.1~0.9, 9개)을 `p10`~`p90` 이름으로 돌려준다. 입력은 timesfm3 한계(15,360개)보다 길면 모델이 최근 값만 쓰며, `input_summary.used_count` 에 표시한다.
  - CSV 허용 폴더는 환경 변수 `TIMESFM_MCP_ALLOWED_DIRS` 로 바꿀 수 있고, 기본값은 D4 제안(`data\`, `work\`)이다.
- 시험: [work/timesfm_mcp_test/test_mcp.py](../work/timesfm_mcp_test/test_mcp.py) — 서버를 단독으로 띄우고 14개 항목 **모두 통과**.
  - `/health`, `/predict`, MCP 도구 목록 2개, `forecast` 결과 = `/predict` 결과, 분위수 9개와 p10 ≤ p50 ≤ p90, `forecast_csv` 결과 = `forecast` 결과, `last_n`, 허용 폴더 밖 경로 거부(`C:\Windows\win.ini`), 없는 열 거부, 값 1개 거부.
- 측정: 모델 로드 3초, GPU 0 사용량 약 1.5G 증가. `stop-agent.ps1` 이 이 서버를 timesfm 서비스로 찾아 정상 종료.
### 4~6단계 결과 (2026-12-13)

- config: [configs/qwen4-35b-hermes-timesfm.json](../configs/qwen4-35b-hermes-timesfm.json) — `qwen4-35b-hermes` + `qwen27b-timesfm` 의 timesfm 서비스. 시작 실측: llama-server 24초, TimesFM 3초, Hermes 앱 2초.
- Hermes: `%LOCALAPPDATA%\hermes\config.yaml` 을 `config.yaml.bak.20261213_mcp` 로 백업한 뒤 파일 끝에 추가 (원래 `mcp_servers` 항목은 없었다). Hermes 에는 mcp 2.0.0 클라이언트가 들어 있다.
  ```yaml
  mcp_servers:
    timesfm:
      url: "http://127.0.0.1:8081/mcp"
      timeout: 300
      connect_timeout: 30
  ```
  - `hermes mcp list` → `timesfm ✓ enabled`, `hermes mcp test timesfm` → 연결 성공(4초), 도구 2개 발견.
- Claude Code: 프로젝트 루트 [.mcp.json](../.mcp.json) 추가 (`type: http`, 같은 주소). 이 세션을 시작한 뒤에 만들어서 **아직 Claude 쪽 호출은 시험하지 못했다.** Claude Code 를 다시 시작하면 이 서버를 쓸지 승인을 묻는다.
- Hermes(Qwen4) 실제 시험 — 명령줄 한 번 실행(`hermes.exe -z "..."`, 데스크톱 앱과 같은 `config.yaml`). 도구 이름은 알려주지 않았다.
  1. "sample.csv 의 close 열로 다음 12스텝 예측, 처음 3개·p10/p90 첫 값·입력 개수" → `forecast_csv` 호출. 예측 135.71, 135.48, 135.45 (REST 직접 호출 135.7114, 135.4771, 135.4506 과 같음), 입력 200개. 33초.
  2. "10, 12, …, 28 다음 4개를 TimesFM 으로" → `forecast` 호출. 30, 32, 34, 36. 23초. "분위수도 모두 같은 값"이라는 답도 REST 로 직접 확인한 결과와 같았다 (등차수열이라 p10~p90 이 모두 같음).
  - 서버 로그에는 `/mcp` 요청만 있고 `/predict` 는 없었다 — 터미널 curl 이 아니라 MCP 도구로 불렀다.
- 확인 못 한 것: Hermes 데스크톱 앱 창에서의 대화, Claude Code 쪽 호출.

## 7. 결정

| # | 결정 | 내용 | 상태 |
|---|---|---|---|
| D1 | MCP 패키지 | conda `agents` 에 `mcp` 2.3.0 설치 | ✅ 완료 (사용자) |
| D2 | 붙이는 방식 | 안 A — TimesFM 서버(`timesfm_server.py`)에 `/mcp` 추가 | ✅ 확정 (사용자) |
| D3 | 도구 범위 | `forecast`, `forecast_csv` 2개로 시작 | ✅ 확정 (사용자) |
| D4 | CSV 허용 폴더 | 제안: `D:\dev\project_agents\data\` 와 `D:\dev\project_agents\work\` 아래만 (구현 기본값, 환경 변수로 변경 가능) | ✅ 확정 (사용자) |
| D5 | 새 config 이름 | `qwen4-35b-hermes-timesfm` | ✅ 확정 (사용자) |
| D6 | Hermes·Claude 등록 | Hermes `config.yaml` 백업 후 `mcp_servers.timesfm` 추가, 프로젝트 `.mcp.json` 추가 | ✅ 확정 (사용자) |

## 8. 미리 알아둘 위험

- **mcp 2.x 가 새 버전이다.** 예제·문서 상당수가 1.x(`FastMCP`) 기준이다. Hermes 의 MCP 클라이언트 버전과 잘 맞는지는 5단계에서 확인한다. 안 맞으면 `mcp<2` 로 내리는 방안이 있다.
- **Qwen4 의 Hermes 도구 호출은 아직 시험 단계다.** 도구를 안 부르거나 인자를 틀리면, Hermes 스킬에 "시계열 예측은 `mcp_timesfm_*` 도구를 써라" 같은 짧은 안내를 추가한다.
- **보안.** 서버는 127.0.0.1 에서만 듣고 인증이 없다 (llama-server 와 같은 조건). `forecast_csv` 는 허용 폴더만 읽게 막는다. Claude 에서 호출하면 입력 숫자와 결과가 Claude 대화(외부 서비스)로 나간다 — 공개 시세 같은 데이터만 쓴다.
- **TimesFM 입력 길이 한계**는 확인하지 않았다. 아주 긴 CSV 는 `last_n` 으로 자른다.
