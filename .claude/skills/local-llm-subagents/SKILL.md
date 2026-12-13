---
name: local-llm-subagents
description: 로컬 LLM 을 쓰는 Claude Code 서브에이전트(현재 qwen4-local → Qwen4-35B-A3B, llama-server 127.0.0.1:8080)를 관리한다. 작업을 로컬 모델에 맡기기 전 서버 확인·시작, 서브에이전트 호출 방법, 결과 검증, 작업 후 종료, 새 로컬 모델 서브에이전트 추가와 비교 테스트 절차를 담는다. "Qwen4한테 시켜", "로컬 모델로 만들어", "아이템/적/대사 데이터 생성해", "서브에이전트 상태", "로컬 LLM 서브에이전트 추가/교체", "모델 비교 테스트" 같은 요청이나, 정해진 형식의 대량 생성 작업을 맡길 때 사용한다.
---

# local-llm-subagents

로컬 LLM 을 돌리는 서브에이전트를 관리하는 스킬. 서버 자체의 시작·종료 명령과 config 형식은 `local-agent` 스킬이 담당하고, 이 스킬은 **서브에이전트에 일을 맡기는 흐름**을 담당한다.

## 1. 역할 분담 (사용자 확정, 2026-12-06)

| 역할 | 담당 | 비고 |
|---|---|---|
| 계획 관리, 설계, 판단, 최종 글쓰기 | **메인 Claude 세션** | 대사·설명문 같은 한국어 글도 Claude 가 쓴다 |
| 실제 작업: 정해진 형식의 데이터 대량 생성, 아이디어 대량 생성, 작은 독립 코드 | **`qwen4-local`** (로컬 Qwen4) | 무료·로컬, 약 98 tok/s |
| 가끔: 자료 조사 분석, 아이디어 검토 | `gemini-research` (외부 Gemini) | 이 스킬 범위 밖. 프롬프트가 구글로 나감 |

`qwen4-local` 에 맡기지 않는 것: 설계 결정, 여러 파일에 걸친 코드 수정, 인터넷이 필요한 일, 품질 좋은 한국어 문장이 최종 결과물인 일(초안은 가능, 마무리는 Claude).

## 2. 서브에이전트 목록

| 서브에이전트 | 모델 | config | 서버 | 정의 파일 |
|---|---|---|---|---|
| `qwen4-local` | Qwen4-35B-A3B Q4_K_M (ggml-org) | `qwen4-35b` | llama.cpp b13026, `127.0.0.1:8080` | `D:\dev\project_agents\.claude\agents\qwen4-local.md` |

- 서브에이전트 자체는 Claude(haiku)로 돌고, `D:\dev\project_agents\scripts\ask-local.ps1` 로 서버에 요청한다. 로컬 모델을 서브에이전트 모델로 직접 지정할 수는 없다.
- 서브에이전트는 서버를 켜거나 끄지 않는다. **서버 관리는 메인 세션의 일이다.**

## 3. 맡기기 전: 서버 확인 (매번)

```powershell
try { $h = Invoke-RestMethod http://127.0.0.1:8080/health -TimeoutSec 3; (Invoke-RestMethod http://127.0.0.1:8080/props).model_path } catch { "8080 꺼짐" }
& D:\dev\project_agents\scripts\start-agent.ps1 -List   # 참고용
```

| 상태 | 할 일 |
|---|---|
| `model_path` 가 `...\qwen4-35b-a3b\...` | 바로 맡긴다 |
| 8080 꺼짐, 다른 GPU 구성도 안 떠 있음 | `start-agent.ps1 -Config qwen4-35b` 로 켜고 진행 (약 21초). 켰다는 사실을 사용자에게 알린다 |
| 8080 에 다른 모델(27B 등)이 떠 있거나 ComfyUI·Strata 가 떠 있음 | **먼저 사용자에게 묻는다.** 시작하면 그 구성이 종료된다 (GPU 를 나눠 쓸 수 없음) |

시작·종료 명령과 주의점은 `local-agent` 스킬을 따른다.

## 4. 맡기는 방법

**게임 작업이면 먼저 `game-dev` 스킬을 따른다.** 사용자가 승인한 기획서(`games\<게임이름>\game_plan.md`)가 없으면 맡기지 않는다. 프롬프트의 과제·형식·규칙은 기획서 5절(상세 사양)과 7절(완료 기준)을 그대로 옮겨 쓰고, 서브에이전트가 기획서에 없는 것을 정하게 하지 않는다.

Agent 도구로 `subagent_type: "qwen4-local"` 을 부른다. 프롬프트에 반드시 넣을 것:

1. **과제**: 무엇을 몇 개 만드는지, 테마
2. **정확한 출력 형식**: JSON 이면 필드 이름·타입·허용값 전부
3. **검사할 규칙**: 개수, 고유성, 수치 범위, 관계 규칙 (서브에이전트가 이걸로 검사·재시도한다)
4. **출력 파일 경로**: `D:\dev\project_agents\work\qwen4\<작업명>\result.json` 처럼
5. 생각 모드: 계획이 필요한 과제는 켜고(기본), 단순 채우기는 `-NoThink` 를 쓰라고 지시

팁:
- **동시 실행**: llama-server 는 슬롯 4개라 서브에이전트를 최대 4개까지 동시에 돌릴 수 있다. 다만 동시에 돌리면 요청 하나당 속도는 떨어진다. 큰 작업(아이템 200개 등)은 20~30개 단위로 나눠 병렬로 맡긴다.
- **게임 프로젝트 파일에 바로 쓰게 하지 않는다.** 서브에이전트는 작업 폴더에만 쓴다. 검증한 뒤 메인 세션이 프로젝트로 옮긴다.

## 5. 결과 검증 (메인 세션)

서브에이전트의 "통과" 보고를 그대로 믿지 않는다. 메인 세션에서 직접 확인한다.

- JSON 은 PowerShell `ConvertFrom-Json` 으로 읽어 개수·고유성·규칙을 다시 센다.
- 코드는 실제로 실행해 본다 (예: TypeScript 는 Node 24 로 직접 실행 가능, 테스트 예시 `work\compare\t3-test.mjs`).
- 한국어 문장이 최종 결과물이면 Claude 가 다듬는다 (Qwen4 는 어색한 표현이 섞임: 예 "양말 한 수", "한 번만 공격을 당한다").
- 사용자에게는 서브에이전트 통계(시간, 토큰, 속도, 재시도 횟수)와 직접 검증한 결과를 함께 보고한다.

## 6. 작업이 끝나면

Qwen4 서버는 VRAM 약 25G, 프로세스 RAM 약 25G 를 차지한다. 맡길 작업이 끝났으면 **계속 켜 둘지 사용자에게 한 줄로 묻는다.** 사용자가 끄라고 하면 `stop-agent.ps1 -Config qwen4-35b`.

## 7. 문제 해결

| 증상 | 원인 / 조치 |
|---|---|
| 서브에이전트가 "server not running"(exit 2) 보고 | 3절대로 서버 확인 후 시작하고 다시 맡긴다 |
| `finish=length`, 내용이 비거나 잘림 | 생각이 길어 토큰 한도에 걸림. `-MaxTokens` 를 올리거나(최대 32768 권장) 단순 과제면 `-NoThink` |
| `json_valid=False` (exit 4) | 서브에이전트가 최대 2회 재시도한다. 계속 실패하면 개수를 줄이거나 스키마를 단순화 |
| 속도가 30 tok/s 안팎으로 느림 | 8080 에 Qwen3.8-27B 가 떠 있을 가능성. `/props` 의 `model_path` 확인 |
| 서버 오류 원인 확인 | `D:\dev\project_agents\bin\llama.cpp-b13026\server.err.log` |

## 8. 새 로컬 모델 서브에이전트 추가·교체

프로젝트 규칙(`.claude\CLAUDE.md`)에 따라 모델·양자화·배포처 선택은 **사용자와 먼저 정하고**, 계획 문서를 만든 뒤 실행한다. 참고 사례: `docs\qwen4_install_plan_20261207.md`, `docs\work_log_20261206_0000.md`.

1. **보안**: 배포처 신뢰 순위(1순위 `ggml-org`, 공식 원본은 `Qwen/` 등 제작사, 개인 계정·"Uncensored" 금지)를 지키고, 다운로드 후 SHA256 을 Hugging Face 값과 비교한다. llama.cpp 는 GitHub 공식 릴리스만, 서버는 `127.0.0.1` 만.
2. **config**: `configs\<이름>.json` 추가 (`local-agent` 스킬 4절 형식). 새 아키텍처면 llama.cpp 새 빌드를 **별도 폴더**에 두고 `server_exe` 로 지정한다. Hermes 에 연결하지 않는 보조용이면 `hermes.launch: false`.
3. **비교 테스트**: 같은 프롬프트로 기존 모델과 비교한다.
   ```powershell
   & D:\dev\project_agents\work\compare\run-compare.ps1 -Label <모델라벨>     # 8080 에 떠 있는 모델로 T1~T4 실행
   & D:\dev\project_agents\work\compare\check-compare.ps1 -Label <모델라벨>   # 자동 채점
   ```
   기준 결과(2026-12-06): Qwen4 와 Qwen3.8-27B 모두 자동 채점 전부 통과, 4개 합계 Qwen4 약 2분 / 27B 약 8분.
4. **서브에이전트 정의**: `qwen4-local.md` 를 복사해 새 이름으로 만든다. 다른 포트를 쓰면 프롬프트 안의 `ask-local.ps1` 호출에 `-BaseUrl http://127.0.0.1:<포트>` 를 넣는다 (스크립트는 127.0.0.1/localhost 외 주소를 거부한다).
5. **문서**: 이 스킬의 2절 목록, `local-agent` 스킬의 config 표, `docs\plan.md`, 작업 로그를 갱신한다.
