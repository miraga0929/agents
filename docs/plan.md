# 로컬 개인 에이전트 시스템 구축 계획

목표: `llama.cpp` + Hermes Agent 기반 로컬 개인 AI 에이전트 시스템을 구축하고, TimesFM-3.0을 연동해 주가/시계열 데이터 분석에 활용한다. 설계 배경은 [00_Design.md](../../vaults/05_Develop_AI_Agents/01_SetupAIAgents/00_Design.md) 참고.

## 0. 사전 준비: Python 가상환경 분리 — ✅ 완료 (2026-09-07)

현재 conda에 `base`, `pyenv`, `webui` 환경이 있고 다른 프로젝트가 이미 사용 중이므로, 이 프로젝트 전용 환경을 새로 만들어 격리한다.

```powershell
conda create -n agents python=3.11 -y
conda activate agents
```

- `agents` 환경 생성 완료 (Python 3.11.16, `C:\Users\paul7\.conda\envs\agents`).
- `pip install -U "huggingface_hub[cli]"` 로 `hf` CLI 설치 완료 (huggingface_hub 1.30.0 — 최신 버전은 `[cli]` extra 없이도 `hf` 명령이 기본 포함됨).

- 이름은 `agents`로 통일 (프로젝트 디렉토리명과 일치시켜 혼동 방지).
- 이후 모든 pip 설치(TimesFM, llama-cpp-python 등)는 이 환경 안에서만 수행.
- Hermes Agent 자체는 공식 설치 스크립트가 **자체 venv를 별도로 격리 관리**하므로 (`~/.hermes/` 내부, uv 기반 Python 3.11), `agents` conda 환경과는 독립적으로 동작함 — 이 둘을 섞지 않는다.
  - conda `agents` 환경: TimesFM 실행, 데이터 분석/전처리 스크립트, llama.cpp Python 바인딩 테스트 등에 사용.
  - Hermes 자체 venv: Hermes 설치 스크립트가 알아서 관리하므로 손대지 않음.

## 1. 모델 다운로드 — ✅ 완료 (2026-09-07)

### 1-1. Qwen3.8-27B (GGUF, 메인 LLM) — ✅ 완료
- 배포처: `unsloth/Qwen3.8-27B-GGUF` (Unsloth Dynamic v3 양자화).
- 선택한 양자화: **UD-Q4_K_XL** (단일 파일 `Qwen3.8-27B-UD-Q4_K_XL.gguf`, 실다운로드 크기 16.35GB).
- 저장 위치: `D:\dev\project_agents\models\qwen3.8-27b\Qwen3.8-27B-UD-Q4_K_XL.gguf`
- 다운로드: `agents` conda 환경의 `hf` CLI(`hf download unsloth/Qwen3.8-27B-GGUF "Qwen3.8-27B-UD-Q4_K_XL.gguf" --local-dir ...`) 사용.
  - 주의: 이 저장소는 양자화별로 폴더가 아니라 **루트에 단일 파일**로 배포됨 (`UD-Q4_K_XL/*` 같은 폴더 include 패턴은 매칭 실패하니 정확한 파일명 지정 필요).
  - 주의: `conda run -n agents hf ...` 형태는 Windows에서 내부적으로 DOSKEY/chcp 호출 실패로 다운로드가 조용히 실패함(exit code 1, 아무 파일도 안 받아짐). `C:\Users\<user>\.conda\envs\agents\Scripts\hf.exe`를 직접 호출하는 방식으로 우회함.

### 1-2. TimesFM-3.0 — ✅ 완료
- `google/timesfm-3.0-pytorch` (HuggingFace, ~0.3B, PyTorch, safetensors, 실다운로드 `model.safetensors` 1.26GB).
- **라이선스 주의**: TimesFM Non-Commercial License v1.0 — 비상업적 개인 용도로만 사용 가능. 상업적 활용 계획이 있다면 별도 검토 필요.
- 저장 위치: `D:\dev\project_agents\models\timesfm-3.0\`
- 다운로드: 동일하게 `hf.exe` 직접 호출로 완료.
- `agents` conda 환경에 `torch`(cu126) + `timesfm[torch]`(PyPI 배포명은 `timesfm`, import는 `timesfm3`) + `fastapi` + `uvicorn` 설치 완료. 상세는 4번 섹션 참고.

## 2. llama.cpp 다운로드 및 서버 셋업 — ✅ 완료 (2026-09-07)

- 소스: https://github.com/ggml-org/llama.cpp
- 드라이버 확인: 596.49, CUDA 13.2, RTX 3090 듀얼(각 24GB) 인식됨.
- 설치 방식: 공식 사전빌드 CUDA 바이너리 사용 (소스 빌드 아님).
  - 버전: `b10834`, Windows x64 CUDA 13.3 빌드 (`llama-b10834-bin-win-cuda-13.3-x64.zip` + `cudart-llama-bin-win-cuda-13.3-x64.zip`).
- 설치 위치: `D:\dev\project_agents\bin\llama.cpp\`
- 검증 완료:
  - `llama-server.exe --version` → `0.4.0-dev (build 10834)` 정상 출력.
  - `llama-server.exe --list-devices` → `CUDA0`, `CUDA1` 각각 RTX 3090 24575 MiB로 인식.
- Qwen3.8-27B GGUF(UD-Q4_K_XL, 16.35GB) 로드 및 서빙 테스트 완료:
  - 실행: `llama-server.exe -m ...\Qwen3.8-27B-UD-Q4_K_XL.gguf -c 65536 -ngl 999 --host 127.0.0.1 --port 8080`
  - 컨텍스트는 처음 32768(32K)로 띄웠다가, Hermes Agent가 최소 64K 컨텍스트를 요구해 65536(64K)로 재조정함. `-ngl 999`로 전 레이어 GPU 오프로딩, GPU 지정 없이 두 장 모두 인식되도록 둠 (16GB대 모델은 GPU 1장에도 들어가지만 여유 확보 차원).
  - 헬스체크: `curl http://127.0.0.1:8080/health` → `{"status":"ok"}`
  - `/v1/chat/completions` 실제 요청 테스트 정상 응답 확인 (한국어 질의응답, ~38.6 tok/s).
  - 로그: `D:\dev\project_agents\bin\llama.cpp\server.out.log` / `server.err.log`
  - 현재 서버는 별도 프로세스로 백그라운드 실행 중 (터미널 세션에 매이지 않음). 재부팅 시 수동 재시작 필요 — 상시 구동은 이후 서비스/스크립트화 검토.

## 3. Hermes Agent 다운로드 및 서버 셋업 — ✅ 완료 (2026-09-07)

- **결론: 공식 install 스크립트 사용 (repo 수동 clone 불필요)** — 실제로 이 방식으로 설치 진행.
  - Windows: PowerShell에서 `iex (irm https://hermes-agent.nousresearch.com/install.ps1)`
  - 실제 설치 결과 경로 (문서상 `~/.hermes/`와 달리 실제로는 다음 경로 사용됨):
    - 코드: `C:\Users\paul7\AppData\Local\hermes\hermes-agent\`
    - 설정: `C:\Users\paul7\AppData\Local\hermes\config.yaml`
    - API 키: `C:\Users\paul7\AppData\Local\hermes\.env`
    - 실행 바이너리: `C:\Users\paul7\AppData\Local\hermes\bin\hermes.exe`
  - 설치 스크립트가 uv, Git, Node.js, ripgrep, ffmpeg까지 자동 확인/설치, repo clone, Python 3.11 venv 구성까지 전부 처리함.
  - **이슈 1**: `uv.lock` 동기화 오류(`--locked` 플래그 문제)가 있었으나 인스톨러가 자체 fallback 경로로 넘어가 설치 자체는 완료됨.
  - **이슈 2**: 설치 마지막 단계의 대화형 프로바이더 선택 마법사가 비대화형 PowerShell 세션에서 `NoConsoleScreenBufferError`로 실패 → curses 기반 UI라 콘솔 버퍼가 없는 환경(자동화 셸)에서는 못 돌아감. 이 때문에 기본값(OpenRouter 경유 Claude Opus)이 그대로 남아있었음 → 아래처럼 비대화형 명령으로 직접 수정.
- **LLM 프로바이더를 로컬 llama.cpp로 연결 (완료)**:
  - Hermes는 llama.cpp/Ollama/vLLM 등 로컬 OpenAI 호환 엔드포인트를 위해 전용 `custom` provider profile을 내장하고 있음 (`plugins/model-providers/custom/__init__.py`, alias에 `llama.cpp` 포함).
  - `hermes config set model.provider custom`
  - `hermes config set model.base_url "http://127.0.0.1:8080/v1"`
  - `hermes config set model.default "qwen3.8-27b"`
  - 검증: `hermes -z "1+1은 몇이야? 숫자만 답해."` → `2` 정상 응답 (llama-server를 경유해 실제 로컬 Qwen 모델이 답변).
  - 주의: `hermes model` / `hermes setup model`은 대화형 전용 커맨드라 비대화형 세션에서 사용 불가 — 위처럼 `hermes config set`으로 직접 키를 지정해야 함.
- 남은 설정 (다음 단계에서 필요시 진행):
  - `hermes config set` 으로 세부 옵션(메모리 경로 등) 추가 조정.
  - TimesFM 실행 함수와 뉴스/공시 스크래핑 도구를 Hermes 스킬(`SKILL.md`)로 등록해 툴 콜링 연결.

### 3-1. Hermes 데스크톱 앱(UI) 빌드 — ✅ 완료 (2026-09-07)

터미널 채팅만으로는 UI가 아쉬워서, Hermes가 기본 내장하는 Electron 데스크톱 앱을 빌드함 (다른 옵션으로 `hermes dashboard`(웹 대시보드, 127.0.0.1:9119)도 있었으나 데스크톱 앱을 선택).

- 빌드: `hermes desktop --build-only` (npm install + Electron 패키징, 최초 1회 수 분 소요).
- 결과물: `C:\Users\paul7\AppData\Local\hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe` (214MB).
- **검증 한계**: 이 프로젝트 작업은 비대화형 자동화 셸(터미널 도구)에서 수행되는데, GUI 앱은 이 환경에 표시할 디스플레이가 없어 창이 뜨는지 여부를 직접 확인할 수 없었음. 대신 `logs\agent.log`를 보면 이전 CLI 세션에서 llama-server(custom provider, qwen3.8-27b)로 정상적으로 대화가 오간 기록은 확인됨 — 백엔드 연결 자체는 검증됨. **실제 창이 뜨는지는 사용자가 직접 실행해서 확인 필요.**

### 3-2. 실행 스크립트 — ✅ 완료, 사용자 확인으로 데스크톱 창 정상 동작 검증됨 (2026-09-07)

매번 수동으로 `Start-Process`를 치는 대신, llama-server 기동 + Hermes 실행을 한 번에 처리하는 스크립트를 작성함.

- **[scripts/start-agent.ps1](../scripts/start-agent.ps1)**
  - llama-server가 이미 `http://127.0.0.1:8080/health`에 응답하면 재사용, 아니면 숨겨진 백그라운드 프로세스로 새로 기동 (로그: `bin\llama.cpp\server.out.log` / `server.err.log`).
  - `/health`를 폴링해 모델 로드 완료까지 대기 (기본 최대 180초, 파라미터로 조정 가능).
  - 준비되면 Hermes 데스크톱 앱(`Hermes.exe`)을 실행.
  - 모델 경로, 컨텍스트 크기(기본 65536), 포트, 데스크톱 앱 경로 등은 전부 파라미터로 오버라이드 가능.
  - 스크립트/앱을 닫아도 llama-server 프로세스는 백그라운드에 남아 있음.
- **[scripts/stop-agent.ps1](../scripts/stop-agent.ps1)**
  - 백그라운드에 남아있는 `llama-server` 프로세스를 찾아 종료.
- 검증 완료: 경로 존재 여부(`llama-server.exe`, `Hermes.exe`, 모델 파일), `/health` 폴링 로직, llama-server 기동(9초 소요) — 전부 정상.
- 사용자가 직접 `scripts\start-agent.ps1`을 실행해 Hermes 데스크톱 창이 정상적으로 뜨는 것을 확인함. llama.cpp + Hermes Agent(데스크톱 UI) 로컬 파이프라인 1~3단계 end-to-end 동작 확인 완료.

## 4. TimesFM-3.0 HTTP 서버 구축 — ✅ 서버 완료 (2026-09-07), ✅ MCP 연동 완료 (2026-12-13)

TimesFM은 LLM이 아니라 순수 수치 예측 모델이라 "대화 상대"가 아닌 **Qwen(Hermes)이 필요할 때 호출하는 도구**로 연결한다. 두 가지 방식(CLI 스킬 vs 경량 HTTP 서버) 중 **경량 HTTP 서버 방식을 채택** — llama-server와 동일한 패턴으로 상시 로드해두면 응답이 빠르고 구조가 일관됨.

- 구현: **[services/timesfm_server.py](../services/timesfm_server.py)** (FastAPI)
  - `GET /health` — 헬스체크(모델 로드 여부 포함)
  - `POST /predict` — `{"context": [과거 값들], "horizon": N, "return_quantiles": true}` → `{"forecast": [...], "quantiles": [...]}`
  - 모델은 첫 요청 시 지연 로딩(싱글턴)해 프로세스 생애주기 동안 한 번만 로드.
- 실제 TimesFM 3.0 파이썬 API는 공식 저장소의 데모 노트북(`timesfm3-usage/notebooks/promotion_and_synthetic_parity_demo.ipynb`)에서 직접 확인해 반영함: `from timesfm3 import TimesFM3Forecaster`, `TimesFM3Forecaster.from_pretrained(path, per_core_batch_size=4)`, `.predict(context=, horizon=, return_quantiles=)` → `.forecast`, `.quantiles`.
  - 주의: WebFetch로 조사했을 때 클래스명이 `TimesFM3Evaluator`/`ModelConfig`로 잘못 요약된 적이 있었음 — 실제로는 `TimesFM3Forecaster`. 이런 API 디테일은 WebFetch 요약만 믿지 말고 원본 노트북/소스를 직접 받아 확인 필요.
- 검증 완료:
  - 로컬 경로(`D:\dev\project_agents\models\timesfm-3.0`)에서 로드 테스트: 2.18초, `device=cuda`.
  - HTTP 통합 테스트: 포트 8081에서 기동 후 `/health` 확인, `/predict`에 1~20 선형 시계열 + horizon=5 요청 → `[21, 22, 23, 24, 25]` 정확히 예측.
- **[scripts/start-agent.ps1](../scripts/start-agent.ps1)/[stop-agent.ps1](../scripts/stop-agent.ps1)에 통합 완료**: llama-server와 동일한 패턴(이미 떠 있으면 재사용 / 없으면 백그라운드 기동 / `/health` 폴링 / 종료 시 프로세스 탐지·종료)으로 TimesFM 서버(포트 8081)도 함께 관리하도록 확장. `stop-agent.ps1`은 `python.exe -m uvicorn timesfm_server:app` 커맨드라인을 가진 프로세스를 찾아 종료.

### 두 모델(Qwen ↔ TimesFM)이 실행 시 오가는 방식

MCP를 쓰는 게 아니라 **Hermes에 내장된 자체 스킬/툴 콜링 시스템**을 사용한다. 사용자가 "TimesFM 돌려줘"라고 직접 명령할 필요 없음:

1. 사용자가 Hermes 데스크톱 앱에서 자연어로 요청 (예: "삼성전자 최근 60일 종가로 5일 뒤까지 예측해서 리포트 만들어줘").
2. Qwen3.8-27B(llama-server 경유)가 요청을 분석해 시계열 예측 도구가 필요하다고 스스로 판단.
3. Hermes 스킬(`SKILL.md`)에 "시계열 예측이 필요하면 `POST http://127.0.0.1:8081/predict`를 호출하라"는 지침이 등록되어 있으면, Qwen이 자동으로 도구 호출(tool call) 생성.
4. TimesFM 서버가 예측값 JSON 반환.
5. Qwen이 그 수치와 (필요시) 뉴스/공시 등 정성적 정보를 종합해 자연어 리포트로 응답.

즉 Qwen과 TimesFM 둘 다 상시 백그라운드 서버로 떠 있고, 사용자는 Hermes 하나와만 대화하면 되며 어느 모델을 언제 쓸지는 Qwen이 스킬 정의를 참고해 스스로 판단한다.

**→ 2026-12-13 MCP 로 해결**: 3번의 Hermes 스킬 대신 TimesFM 서버에 MCP 엔드포인트를 붙여 Hermes 가 도구로 직접 부르게 했다. [timesfm_mcp_plan_20261213.md](timesfm_mcp_plan_20261213.md) 참고. 아래는 당시 기록.

(당시) **미완료 — 다음 단계**: 위 3번의 `SKILL.md`가 아직 작성되지 않음. 이게 있어야 Qwen이 TimesFM 호출을 실제로 트리거함. 그 전까지는 TimesFM 서버가 떠 있어도 Hermes가 "언제 써야 하는지" 모르는 상태 (수동으로 curl 등으로 호출하는 것은 가능).

## 5. Qwen4-35B-A3B 도입 — ✅ 설치 완료 (2026-12-06, 예정보다 하루 앞당김), 비교 테스트는 진행 중

- **설치 결과**: `ggml-org` Q4_K_M(SHA256 확인) + llama.cpp b13026(별도 폴더) + config `qwen4-35b`. 준비 21초, 생성 약 98 tok/s(Qwen3.8-27B 의 약 2.5배), 64K 컨텍스트 정상. Claude Code 서브에이전트 `qwen4-local` 로 연결, 게임 아이템 JSON 생성 테스트(T1) 통과. 상세는 [work_log_20261206_0000.md](work_log_20261206_0000.md).
- **남은 일**: Qwen3.8-27B 와 T1~T4 비교 → 역할 범위(D5) 결정, CPU 쪽에 남은 모델 약 11G 원인 확인, `--api-key` 적용 여부 결정.

- 게임 개발 보조 모델 후보로 Qwen3.8-27B, Inkling 2 Mini, Qwen4-35B-A3B 를 비교한 결과 Qwen4-35B-A3B 를 설치해 시험하기로 함 (2026-12-06). Inkling 2 Mini 는 제외.
- 기존 llama.cpp(b10834)와 Qwen3.8-27B 구성은 그대로 두고, 새 llama.cpp 빌드를 별도 폴더에 설치하는 방향.
- 실행 전에 확정할 결정(양자화, llama.cpp 설치 방식, 포트, 컨텍스트, 역할 범위), 단계별 작업 순서, 비교 테스트 항목은 [qwen4_install_plan_20261207.md](qwen4_install_plan_20261207.md) 참고.

## 진행 순서 요약

1. ✅ `conda create -n agents python=3.11` 로 격리 환경 생성
2. ✅ Qwen3.8-27B GGUF, TimesFM-3.0 가중치 다운로드
3. ✅ llama.cpp(CUDA 빌드) 설치 후 `llama-server`로 Qwen 모델 서빙 확인
4. ✅ Hermes Agent 공식 인스톨러 실행 → `hermes config set`으로 llama.cpp 엔드포인트 연결, 데스크톱 UI 빌드
5. ✅ TimesFM을 HTTP 서버로 구축, 실행 스크립트에 통합
6. ✅ TimesFM 호출 연동 — Hermes 스킬 대신 **MCP** 로 구현 (2026-12-13). TimesFM 서버에 `/mcp`(도구 `forecast`, `forecast_csv`)를 붙이고 Hermes·Claude Code 에 등록. Hermes(Qwen4)가 자연어 요청만으로 도구를 호출하는 것까지 확인 — [timesfm_mcp_plan_20261213.md](timesfm_mcp_plan_20261213.md)
7. ⬜ 뉴스/공시 스크래핑 도구 연동 (정성적 분석용)
8. ⬜ 실제 종목 데이터로 end-to-end 리포트 생성 테스트
9. 🔶 Qwen4-35B-A3B 설치 ✅ (2026-12-06) / Qwen3.8-27B 와 비교 테스트 ⬜ — [qwen4_install_plan_20261207.md](qwen4_install_plan_20261207.md), [work_log_20261206_0000.md](work_log_20261206_0000.md)

작업 상세 기록은 [work_log_20260907_0000.md](work_log_20260907_0000.md) 참고.
