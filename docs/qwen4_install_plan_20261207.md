# Qwen4-35B-A3B 도입 검토 및 설치 계획 — 2026-12-07 실행 예정

2026-12-06 에 로컬 보조 LLM 후보 세 개(Qwen3.8-27B, Inkling 2 Mini, Qwen4-35B-A3B)를 비교하고, Qwen4-35B-A3B 를 2026-12-07 에 설치하기로 한 계획.
전체 계획은 [plan.md](plan.md), 이전 작업은 [work_log_20261025_0000.md](work_log_20261025_0000.md) 참고.

배경: 게임 개발 계획(`D:\dev\vaults\08_Ideas\GameDevPlan.md`)에서 로컬 모델은 **정해진 JSON 형식에 게임 데이터(아이템, 적, 대사, 밸런스 수치)를 대량으로 채우는 보조 역할**을 맡는다. 구조 설계와 여러 파일 수정은 Claude 가 맡는다. 그래서 독립 코딩 능력보다 **속도, 짧은 생각 시간, 형식 준수**가 중요하다.

---

## 1. 후보 모델 비교 (2026-12-06 조사 기준)

| 항목 | **Qwen4-35B-A3B** | Inkling 2 Mini | Qwen3.8-27B (현재 사용 중) |
|---|---|---|---|
| 개발사 / 출시 | Alibaba / 2026-12-04 | Thinking Machines Lab / 2026-11-20 | Alibaba / 기존 |
| 구조 | 35B 중 토큰당 3B 활성 MoE | 26.4B 중 약 3.4B 활성 MoE, 가운데 12개 층 3회 반복(루프) | 27B dense |
| 컨텍스트 | 네이티브 1M | 자료마다 다름 (1M / Unsloth 예시 32K) | 최대 256K (현재 64K 로 운용) |
| 이미지 입력 | 가능 | 가능 | — |
| 라이선스 | Apache 2.0 | Apache 2.0 | — |
| DeepSWE v1.1 (개발사 발표) | **61.8** | 48.2 | 42.2 |
| Artificial Analysis Intelligence Index (독립) | **25** | 20 | 20 |
| 로컬 속도 (X 개인 테스트, UD-Q4_K_XL, llama.cpp) | **173 t/s** | 107 t/s | 118 t/s |
| 같은 작업의 생각 토큰 (같은 테스트) | **약 4.8K** | 약 10.9K | 약 59.3K |
| Plotly 데이터 분석 (43문제) | 34 통과 | — | **38 통과** |
| 독립 에이전트 코딩 테스트 | — | Qwen3.8-27B 보다 낮음 | Inkling 보다 높음 |

참고: 이 PC 에서 Qwen3.8-27B 실측은 약 38.6 tok/s ([plan.md](plan.md) 2절). X 테스트의 118 t/s 는 다른 하드웨어 수치이므로 절대값이 아니라 **모델 간 상대 비교용**으로만 본다.

### 해석과 주의점

- Qwen4-35B-A3B 가 코딩 점수, 속도, 생각 토큰 모두 가장 좋아 보인다. 생각 토큰이 Qwen3.8-27B 의 1/12 수준이라 응답 대기 시간이 크게 줄어들 것으로 기대된다.
- DeepSWE 수치는 Qwen 자체 발표를 블로그가 옮긴 것이다. 독립 평가(Artificial Analysis)에서도 1위지만 차이는 작다.
- 항상 이기지는 않는다. Plotly 데이터 분석에서는 Qwen3.8-27B 가 앞섰고, Hacker News 의 한 사용자는 **Q4 양자화한 Qwen4 가 자기 코딩 테스트에서 Qwen3.8-27B 보다 못했다**고 보고했다.
- 로컬 속도·생각 토큰 비교는 한 사람의 테스트라 방향성만 참고한다.
- 출시 2일 차라 독립 검증이 적다. **이 PC 에서 직접 비교 테스트(3절 5단계)로 최종 판단한다.**

### 결론

1. **Qwen4-35B-A3B 를 설치해 게임 개발 보조 모델 후보로 시험한다.**
2. **Qwen3.8-27B 는 유지한다.** 기존 Hermes/TimesFM 구성의 기본 모델이자 비교 기준이다.
3. **Inkling 2 Mini 는 제외한다.** Qwen4 가 대부분 항목에서 앞서고, 둘 다 llama.cpp 업데이트가 필요해 수고는 같다.

---

## 2. 실행 전에 확정할 결정 (프로젝트 지침: 선택지가 있는 결정은 먼저 확정)

**2026-12-06 사용자 확정: D1~D5 모두 아래 "추천"대로. 설치를 하루 앞당겨 2026-12-06 에 진행하고, Claude Code 서브에이전트 연결까지 해 보기로 함.**
- 서브에이전트 연결 방식 (사용자 선택): **서브에이전트 + 스크립트.** `.claude/agents/qwen4-local.md`(haiku)가 `agents/scripts/ask-local.ps1` 로 llama-server 에 요청하고 결과를 검사해 돌려준다. (다른 선택지였던 MCP 서버, 별도 Claude Code 세션은 보류)

| # | 결정 | 선택지 | 추천 |
|---|---|---|---|
| D1 | 배포처 + 양자화 | `ggml-org` Q2_K / Q4_K_M / Q8_0 · `unsloth` 등의 Q5·Q6 · 공식 safetensors 를 직접 GGUF 로 변환 | **`ggml-org` 의 Q4_K_M (32.9GB)**. 보안상 가장 믿을 수 있는 배포처다(4절). Q8_0(49GB)은 VRAM 48GB 를 넘어 제외. 원본 BF16 / 공식 FP8 도 제외(아래 참고). |
| D2 | llama.cpp 설치 방식 | 새 빌드를 **별도 폴더**에 설치 / 기존 `bin\llama.cpp` 덮어쓰기 | **별도 폴더.** 기존 `qwen27b`, `qwen27b-timesfm` 구성이 b10834 에서 검증돼 있어 건드리지 않는다. |
| D3 | 포트 | 8080 (기존과 같음, Hermes 설정 그대로 사용) / 별도 포트 | **8080.** LLM 은 한 번에 하나만 띄우는 구조이므로 충돌이 없고 Hermes 설정을 바꾸지 않아도 된다. |
| D4 | 컨텍스트 | 65536 (Hermes 최소 요구) / 더 크게 | **65536 으로 시작.** 안정 확인 후 VRAM 여유를 보고 늘린다. |
| D5 | 역할 범위 | 게임 개발 보조 전용 / Hermes 메인 모델도 교체 | **비교 테스트 후 결정.** 내일은 게임 개발 보조 기준으로만 평가한다. |

### 실제 GGUF 크기 (2026-12-06 `ggml-org/Qwen4-35B-A3B-GGUF` 페이지 확인)

| 양자화 | 크기 | VRAM 48GB 에 들어가나 |
|---|---|---|
| Q2_K | 27.9GB | 들어감 (품질 손실 큼) |
| **Q4_K_M** | **32.9GB** (+ 선택: MTP 보조 파일 Q4_0 1.09GB) | **들어감.** 남는 약 15GB 로 KV 캐시를 감당해야 하므로 64K 컨텍스트가 들어가는지 3단계에서 확인 |
| Q8_0 | 49GB (+ MTP Q8_0 2.01GB) | 안 들어감 |

- 처음 추정(Q4 21~23GB)은 이름의 "35B" 를 기준으로 한 것이라 틀렸다. 실제 파일 크기로 보면 전체 파라미터는 약 57B 로 보인다(Hugging Face 일부 페이지도 57B 로 표기).
- Hugging Face 블로그는 Q6_K 도 낸다고 했지만 ggml-org 저장소에는 없다(2026-12-06 기준). Q6 이 필요하면 `unsloth` 등에서 받아야 하고, 크기가 약 40GB 대로 예상돼 64K 컨텍스트가 빠듯하다.

### 원본(BF16) / 공식 FP8 을 쓰지 않는 이유 (2026-12-06 검토)

- **원본 BF16** (`Qwen/Qwen4-35B-A3B`): 약 70GB 이상이라 VRAM 48GB 에 들어가지 않는다. 시스템 RAM(60GB)으로 넘기면 매우 느리다.
- **공식 FP8** (`Qwen/Qwen4-35B-A3B-FP8`): GPU 상주 가중치가 약 39.7GB 라 두 장을 합쳐 겨우 들어가지만, 컨텍스트가 약 8K 밖에 남지 않는다(Hermes 최소 요구 64K).
- 둘 다 vLLM 이 필요한데 vLLM 은 Windows 를 공식 지원하지 않아 WSL2 / Docker 환경을 따로 만들어야 한다. RTX 3090(Ampere)은 FP8 하드웨어 지원이 없어 변환 경로로 느리게 돌고, vLLM 공식 레시피에도 3090 은 없다.
- 품질이 부족하면 원본 대신 **Q5·Q6 GGUF** 를 검토한다. 다만 ggml-org 에는 없어 `unsloth` 등 다른 배포처가 필요하다(4절 신뢰 순위 참고).

---

## 3. 내일(2026-12-07) 작업 순서

### 0단계. 사전 확인 (약 10분)

- [ ] 2절의 결정 D1~D5 확정
- [ ] [Unsloth Qwen4 가이드](https://unsloth.ai/docs/models/qwen4) 확인
  - 필요한 llama.cpp **최소 빌드 번호** (현재 설치본은 b10834). ggml-org 모델 카드에 따르면 `qwen4_moe` 지원이 들어간 빌드가 필요하다 ([llama.cpp PR #33626](https://github.com/ggml-org/llama.cpp/pull/33626)). 이 PR("model: qwen4")은 **2026-12-03 master 에 병합**됨(커밋 74e7f44). 12-05~06 릴리스(b13005~b13026)는 모두 병합 이후 빌드라 Qwen4 를 지원할 것으로 본다. 2026-12-06 최신은 b13026(Pre-release 표시). 내일 그 시점의 최신 릴리스를 쓴다.
  - 권장 샘플링 파라미터(temperature 등), 생각 모드 on/off 방법
- [ ] [Hugging Face 공식 Qwen4 블로그](https://huggingface.co/blog/qwen4) 에 걸린 링크를 눌러 `ggml-org/Qwen4-35B-A3B-GGUF` 저장소로 이동 (검색으로 찾지 말고 블로그 링크로 들어가 이름이 비슷한 가짜 저장소를 피한다)
  - Q4_K_M 정확한 파일명, 파일 크기(약 32.9GB), SHA256 기록 (파일 페이지에 표시됨)
  - 단일 파일인지 여러 조각(split)인지 확인
- [x] D: 드라이브 여유 공간 확인 (GGUF + llama.cpp 합쳐 40GB 이상) — 2026-12-06 사용자 확인, 약 2.4TB 남음

### 1단계. 새 llama.cpp 설치

- [ ] 공식 사전빌드 CUDA 바이너리 다운로드 (`llama-b<빌드>-bin-win-cuda-13.5-x64.zip` + `cudart-llama-bin-win-cuda-13.5-x64.zip`)
  - 2026-12-06 기준 제공 CUDA 버전은 12.4 와 13.5 (기존에 쓴 13.3 은 없음). 드라이버 596.49 가 CUDA 13.2 로 표시됐으므로, 13.5 빌드가 `--list-devices` 에서 GPU 를 못 잡거나 오류가 나면 **cuda-12.4 빌드**로 바꾼다(12.4 는 현재 드라이버에서 확실히 동작).
- [ ] 설치 위치: `D:\dev\project_agents\bin\llama.cpp-b<빌드번호>\` (기존 `bin\llama.cpp\` 는 그대로 둠)
- [ ] 검증: `llama-server.exe --version`, `llama-server.exe --list-devices` 에서 CUDA0 / CUDA1 인식

### 2단계. 모델 다운로드

- [ ] `C:\Users\paul7\.conda\envs\agents\Scripts\hf.exe` 직접 호출 (`conda run` 은 Windows 에서 조용히 실패하므로 사용 금지, [plan.md](plan.md) 1-1 참고)
- [ ] 저장 위치: `D:\dev\project_agents\models\qwen4-35b-a3b\`
- [ ] 명령 형태 (파일명은 0단계에서 확인한 값으로 교체):
  ```
  hf.exe download ggml-org/Qwen4-35B-A3B-GGUF "<파일명>.gguf" --local-dir D:\dev\project_agents\models\qwen4-35b-a3b
  ```
- [ ] 실제 파일 크기 기록
- [ ] SHA256 확인 — 0단계에서 기록한 값과 같아야 한다:
  ```
  Get-FileHash D:\dev\project_agents\models\qwen4-35b-a3b\<파일명>.gguf -Algorithm SHA256
  ```

### 3단계. 수동 서빙 테스트

- [ ] 기존 LLM 서버 종료 (`stop-agent.ps1`)
- [ ] 실행:
  ```
  <새 llama.cpp 폴더>\llama-server.exe -m <Qwen4 GGUF 경로> -c 65536 -ngl 999 --host 127.0.0.1 --port 8080
  ```
- [ ] `curl http://127.0.0.1:8080/health` → `{"status":"ok"}`
- [ ] `/v1/chat/completions` 한국어 질의응답 확인
- [ ] 생성 속도(tok/s)와 `nvidia-smi` VRAM 사용량 기록

### 4단계. config 추가

- [ ] `agents\configs\qwen4-35b.json` 작성 (`qwen27b.json` 을 바탕으로 `server_exe`, `model_name`, `model_path` 만 교체)
- [ ] `start-agent.ps1 -List` 에 나오는지, `-Plan` 출력이 정상인지 확인
- [ ] `start-agent.ps1 -Config qwen4-35b` 로 시작 → 헬스체크 → `stop-agent.ps1` 로 종료까지 확인

### 5단계. Qwen3.8-27B 와 비교 테스트

같은 프롬프트를 두 모델에 보내 비교한다.

| 테스트 | 내용 | 볼 것 |
|---|---|---|
| T1. 게임 데이터 생성 | 정해진 JSON 스키마로 아이템 20개 생성 | JSON 유효성, 스키마 준수, 중복, 아이디어 다양성 |
| T2. 밸런스 수치 | 주어진 규칙으로 적 10종 스탯 생성 | 규칙 위반 여부, 수치의 일관성 |
| T3. 작은 코딩 | Phaser(TypeScript) 함수 하나 작성 | 동작 여부, 불필요한 코드 |
| T4. 한국어 | 게임 대사 10줄 | 자연스러움 |

- [ ] 테스트마다 응답 시간, tok/s, 생각 토큰 수 기록
- [ ] 결과로 D5(역할 범위) 결정

### 6단계. 문서 정리

- [ ] `work_log_20261207.md` 작성 (실측값, 비교 결과, 문제와 해결)
- [ ] [plan.md](plan.md) 5절과 진행 순서 9번을 완료 상태로 바꾸고 실측 결과 요약 추가
- [ ] `local-agent` 스킬 문서에 `qwen4-35b` 구성 추가
- [ ] 결과가 좋으면 `D:\dev\vaults\08_Ideas\GameDevPlan.md` 기술 스택의 보조 개발 모델을 Qwen4-35B-A3B 로 변경

### 되돌리기

기존 `bin\llama.cpp\`, `models\qwen3.8-27b\`, 기존 config 는 건드리지 않는다. 문제가 생기면 새 llama.cpp 폴더, `models\qwen4-35b-a3b\`, `configs\qwen4-35b.json` 만 지우면 원래 상태로 돌아간다.

---

## 4. 보안 기준

Hermes 는 모델이 도구를 호출하는 구조라, 변조된 모델은 채팅 창에서보다 훨씬 위험하다. 파일 형식(GGUF / safetensors 모두 코드 실행이 없는 데이터 형식)보다 **누가 만든 파일인가**가 더 중요하다.

### 배포처 신뢰 순위

| 순위 | 배포처 | 판단 | 이유 |
|---|---|---|---|
| 1 | **`ggml-org`** | **사용 (기본)** | llama.cpp 를 만드는 팀. Hugging Face 공식 Qwen4 출시 블로그가 llama.cpp 용으로 직접 링크한 저장소이고, 모델 카드에 따르면 공식 `Qwen/Qwen4-35B-A3B` 를 ggml-org 자동 변환 도구로 바꾼 것이다. 믿어야 할 대상이 Qwen + llama.cpp 팀뿐이라 직접 변환하는 것과 사실상 같다. Q2_K / Q4_K_M / Q8_0 제공 (Q6_K 없음). |
| 2 | `Qwen` (공식) | 원본 가중치만 | 원본 제작사. Qwen 이 직접 낸 GGUF 는 없다(공식 모델 카드에 GGUF 언급 없음, `Qwen/Qwen4-35B-A3B-GGUF` 주소는 열리지 않음, 2026-12-06 확인). |
| 3 | `unsloth` | 필요할 때만 | 널리 쓰이는 회사 계정이고 Qwen3.8-27B 도 여기서 받았다. UD(dynamic) 양자화가 필요할 때만 쓴다. 단 루트 파일이 Unsloth 자체 llama.cpp 빌드 전용인 경우가 있었음(Inkling). |
| 4 | `bartowski`, `mradermacher` | 쓸 이유 없음 | 오래 활동한 유명 개인 양자화 제작자. 문제가 알려진 적은 없지만 개인 계정이고, 1순위가 있으므로 굳이 쓰지 않는다. |
| ✕ | 그 밖의 개인 계정 (`AtomicChat`, `SolsticeAI`, `KarLexAI`, `tomngdev`, `ngquocvinh` 등), 이름에 `Uncensored` 가 들어간 파일, 비공식 Docker 이미지 태그(`vllm/vllm-openai:qwen4` 등) | **사용 금지** | 검증되지 않은 업로더. 가중치에 숨긴 동작은 파일을 열어 봐도 알 수 없다. |

### 보안 체크리스트

- [ ] 저장소 이름을 정확히 확인 — `ggml-org/` 로 시작하는지, 비슷한 철자(ggml-0rg, ggmlorg 등)가 아닌지
- [ ] llama.cpp 는 `https://github.com/ggml-org/llama.cpp/releases` 에서만 받는다 (새 빌드에는 과거 GGUF 파싱 취약점 수정도 포함)
- [ ] GGUF 다운로드 후 SHA256 을 Hugging Face 파일 페이지 값과 비교 (2단계)
- [ ] 서버는 `--host 127.0.0.1` 유지, `0.0.0.0` 금지
- [ ] `trust_remote_code` 를 요구하는 방식이 나오면 진행 중단 (다운로드한 파이썬 코드를 실행하는 옵션)
- [ ] 5단계 비교 테스트는 llama-server 에 직접 요청해서 한다. Hermes 연결 테스트를 할 때는 도구(tool)를 최소로 켠다

---

## 참고 자료

- [Qwen4-35B-A3B: Benchmarks, API Pricing and Local Setup (neurohive)](https://neurohive.io/en/news/qwen4-35b-a3b-open-model/)
- [Qwen4-35B-A3B: The First Open-Weight Qwen4 Model (cellcog)](https://cellcog.ai/blog/qwen4-35b-a3b/)
- [Qwen4 35B-A3B: How to Run Locally (Unsloth)](https://unsloth.ai/docs/models/qwen4)
- [Welcome Qwen 4 (Hugging Face 공식 블로그, ggml-org GGUF 링크)](https://huggingface.co/blog/qwen4)
- [Qwen/Qwen4-35B-A3B (원본)](https://huggingface.co/Qwen/Qwen4-35B-A3B) / [Qwen/Qwen4-35B-A3B-FP8](https://huggingface.co/Qwen/Qwen4-35B-A3B-FP8)
- [Qwen4-35B-A3B on vLLM (vLLM 레시피, FP8 메모리 수치)](https://recipes.vllm.ai/Qwen/Qwen4-35B-A3B)
- [Run Qwen4-35B-A3B Locally (computingforgeeks, FP8 두 장 8K 컨텍스트)](https://computingforgeeks.com/run-qwen4-35b-a3b-locally/)
- [unsloth/Qwen4-35B-A3B-GGUF](https://huggingface.co/unsloth/Qwen4-35B-A3B-GGUF) / [bartowski/Qwen4-35B-A3B-GGUF](https://huggingface.co/bartowski/Qwen4-35B-A3B-GGUF)
- [Qwen4 35B A3B Benchmark Results for Data Analysis (Plotly)](https://plotly.com/blog/qwen4-35b-a3b-plotly-data-analytics-bench/)
- [Qwen4 35B A3B benchmarks & pricing (BenchLeader)](https://www.benchleader.com/models/qwen4-35b-a3b)
- [Qwen 4 35B A3B vs Inkling 2 Mini vs Qwen 3.8 27B 로컬 테스트 (X)](https://x.com/analogalok/status/2128738127779099054)
- [Qwen4-35B-A3B 토론 (Hacker News)](https://news.ycombinator.com/item?id=50755448)
- [Introducing Inkling 2 Mini (Thinking Machines Lab)](https://thinkingmachines.ai/news/inkling-2-mini/)
- [Inkling 2 Mini (Unsloth)](https://unsloth.ai/docs/models/inkling-2-mini)
- [Artificial Analysis: Inkling 2 Mini](https://artificialanalysis.ai/articles/inkling-2-mini)
- [Can Inkling 2 Mini replace Qwen 27B for local coding? (botmonster)](https://botmonster.com/ai/can-inkling-2-mini-replace-qwen-27b-for-local-coding/)
- [Inkling 2 Mini vs Qwen3.8 27B (Respan)](https://www.respan.ai/models/compare/inkling-2-mini-vs-qwen3-8-27b)
- [Best Way to Run Qwen 3.6 35B MoE Locally (InsiderLLM, VRAM 추정 참고)](https://insiderllm.com/guides/best-way-run-qwen-3-6-35b-moe-locally/)
