# HANDSOFF — project_agents

마지막 갱신: 2026-12-13 22:30 ([work_log_20261213_2014.md](docs/work_log_20261213_2014.md))

## 지금 상태

- 1단계(llama.cpp + Hermes) ✅, 2단계(로컬 모델 서브에이전트 `qwen4-local`) ✅, 3단계(오케스트레이션으로 게임·이미지·영상 만들기) 🔶 게임 2개 완성.
- 3단계 첫 시험 **hello-square (Love2D, `games\hello-square-love2d\`)**: v2 강아지(4방향 + 걷기 2프레임)까지 Claude 기획 + Qwen4 개발로 완성, 자동 검증 통과(selftest 17/17). 실행은 `run.bat`. 사용자 확인(기획서 7절 7~9) 기록만 남음.
- 두 번째 게임 **puppy-garden (Love2D, `games\puppy-garden-love2d\`)**: 장애물 + 미션 체크리스트, 3스테이지. Qwen4 가 코드 983줄(74%) 작성, selftest 20/20, Claude 검증 7절 1~7 통과. 아이들 반응 좋음(1학년이 재미있다고 함), 요청은 "스테이지 더". 실행은 `run.bat`. 7절 8~10(스테이지별 조작) 기록만 남음.
- 비용 기준(API 환산): puppy-garden 은 Opus 약 $3.9(기획 $1 + 구현·검증 $2.8), Qwen4 GPU 약 18분·전기 약 55원(추정). 상세와 다음 버전 추정은 로그 7절.
- 2026-12-13 21:06 Qwen4 서버를 껐다. 지금 떠 있는 GPU 스택은 없다.
- 모든 게임은 `game-dev` 스킬(기획서 → 승인 → 구현 → 검증)을 따른다.
- Hermes 를 Qwen4 로 쓰는 config `qwen4-35b-hermes` 추가됨. Hermes 의 기본 모델은 아직 27B(`qwen27b`)로 본다.
- **TimesFM MCP 완료 (2026-12-13)**: TimesFM 서버(8081)에 `/mcp`(도구 `forecast`, `forecast_csv`) 추가. Hermes(`config.yaml` 의 `mcp_servers.timesfm`)와 Claude Code(`.mcp.json`)에 등록. Hermes(Qwen4)가 자연어 요청만으로 도구를 호출하는 것 확인. 새 config `qwen4-35b-hermes-timesfm`.
## 최근 한 일

- puppy-garden 기획·구현·검증, 아이들 평가, 토큰·시간·비용(전기 포함) 분석과 다음 버전 추정 → [work_log_20261213_2014.md](docs/work_log_20261213_2014.md) 6~7절
- game-dev 스킬, hello-square v1(사각형)·v2(강아지), `run.bat`, Claude Code timesfm MCP 승인(`settings.local.json`) → [work_log_20261213_2014.md](docs/work_log_20261213_2014.md)
- TimesFM 을 MCP 로 연동 (conda `agents` 에 mcp 2.3.0 설치, 서버 구현, 단독 시험 14개 통과, Hermes 등록과 실제 시험) → [timesfm_mcp_plan_20261213.md](docs/timesfm_mcp_plan_20261213.md)
- 스택 실행 점검, `qwen4-35b-hermes` 추가와 도구 호출 시험, 엔진 비교·결정 → [work_log_20261206_2240.md](docs/work_log_20261206_2240.md) 5~6절
- 저장소 구조 변경, 프로젝트 목적 변경, GameDevPlan 검토, 기록 규칙 → 같은 로그 1~4절
- Qwen4 설치와 비교 테스트 → [work_log_20261206_0000.md](docs/work_log_20261206_0000.md)

## 다음 할 일

- [ ] hello-square: 사용자 확인(기획서 7절 7~9: 화면, 조작, Esc) 결과를 기록하고 상태를 "검증 완료"로
- [ ] Claude Code 에서 TimesFM MCP 호출 시험: `timesfm` 승인은 `settings.local.json` 에 넣어 둠 → `forecast_csv` 로 `work\timesfm_mcp_test\sample.csv` 예측, Hermes 결과와 비교
- [ ] puppy-garden: 7절 8~10(스테이지별 조작) 확인 결과 기록 → 상태 "검증 완료"
- [ ] puppy-garden 다음 버전 기획 (`game-dev` 절차): 아이들 요청대로 스테이지 늘리기. 추정은 로그 7.7절 (A안 스테이지만 3→10: Opus $1.5~2.5, 40~60분)
- [ ] 다음 Qwen4 작업 때 `nvidia-smi --query-gpu=power.draw --format=csv -l 5` 로 전력 기록 → 전기요금 추정 보정
- [ ] `docs\plan.md` 를 새 목적(3단계) 기준으로 정리
- [ ] `agent-progress` mod 가 옛 경로(`agents\status\progress.json`)를 쓰는지 확인
- [ ] GitHub `pskills` 저장소 보관 처리, 문제 없으면 `D:\dev\_backup\project_agents_git_20261206\` 삭제
- [ ] `local-agent` 스킬의 "ComfyUI 는 GPU 한 장(cuda:0)만" 문구 수정 (실제로는 두 장)
- [ ] 개선 과제: Qwen4 의 CPU 쪽 약 11G 원인, `--api-key` 적용 여부

## 정할 것 (사용자 결정 필요)

- puppy-garden 다음 버전 범위: A) 스테이지만 늘리기(추천, 싸고 빠름) / B) 새 요소(열쇠·문, 새 미션)까지? 스테이지 몇 개?
- "사양이 단계별로 적힌 코드 작업은 Qwen4 `-NoThink`" 를 `game-dev`·`local-llm-subagents` 스킬 규칙으로 넣을까? (Claude 추천: 넣기. puppy-garden 에서 생각 모드가 생성 토큰 82%를 낭비)
- 본격 작업의 게임 저장소 위치와 엔진. 시험은 `games\` + Love2D. 사용자는 Godot(C#)을 선호. Godot C# 은 웹 내보내기 제약을 확인해야 함.
- Hermes 메인 모델을 Qwen4 로 바꿀까? (새 세션에서 도구 작업을 써 본 뒤)
- `start-agent.ps1` 이 8080 을 재사용하기 전에 모델 경로를 비교하도록 고칠까?
- Wan 2.2 영상의 용도: 게임 예고편·홍보용인가, 게임과 별개 목표인가?
- `GameDevPlan.md` 의 보조 개발 모델을 Qwen3.8 → Qwen4 로 고쳐도 되나? (vault 는 허락 없이 고치지 않음)
- `.claude\CLAUDE.md` 의 "시계열 분석은 지금의 주 목표가 아니다" 표현을 유지할까, 뺄까?

## 주의할 점

- **8080 을 쓰는 config 끼리 전환할 때는 먼저 `stop-agent.ps1`.** `start-agent.ps1` 은 8080 에 떠 있는 서버를 모델 확인 없이 재사용한다. 전환 후 `/props` 의 `model_path` 를 확인한다.
- Hermes 는 모델을 바꾼 뒤 **새 세션**을 열어야 새 모델로 대화한다. 기존 세션은 원래 모델을 계속 쓴다.
- 오케스트레이션 원칙: 구조와 데이터 형식은 Claude 가 정하고 서브에이전트는 틀 안의 내용만 채운다. 결과는 메인 세션이 검증한 뒤 반영하고 자주 커밋한다. 그림은 그림체를 먼저 고정한다. 어떤 결과물을 어느 모델로 만들었는지 기록한다.
- `docs\plan.md` 는 아직 시계열 분석 기준이라 "다음 단계"가 현재 목표와 다르다. 다음 할 일은 이 파일 기준으로 본다.
- GPU 스택(LLM 서버, ComfyUI)이 이미 떠 있으면 새로 띄우기 전에 사용자에게 묻는다.
- TimesFM MCP 는 TimesFM 이 떠 있는 config(`qwen27b-timesfm`, `qwen4-35b-hermes-timesfm`)에서만 쓸 수 있다. Flash-Next(`qwen-flash`)는 GPU·RAM 이 부족해 TimesFM 과 같이 못 띄운다. Hermes `config.yaml` 백업: `config.yaml.bak.20261213_mcp`.
- 커밋 메시지에 `Co-Authored-By` 줄을 넣지 않는다.
- Love2D 자체 시험은 반드시 20초 제한으로 돌린다 (`main.lua` 가 없으면 검은 창으로 멈춤). 명령은 `game-dev` 스킬에 있다.
- Qwen4 에 코드를 맡길 때 생각 모드를 켜면 생각이 7만~10만 글자로 길어져 `-MaxTokens` 상한(32768까지)에 걸리곤 한다. 단계가 다 적힌 코드는 `-NoThink`, 맵 설계처럼 궁리가 필요한 일만 생각 모드.
- 자체 시험이 통과해도 코드 읽기로 사양을 대조한다 (puppy-garden `main.lua` 의 입력 오류는 시험에 안 걸리고 코드 읽기에서 잡혔다).
- 한 세션에서 1시간 넘게 쉬었다 이어 하면 Claude 캐시가 만료돼 대화 전체를 다시 쓴다(puppy-garden 분석 때 약 $1.5). 긴 휴식 뒤 큰 작업은 새 세션으로.

## 참고 문서

- 프로젝트 규칙과 목적: [.claude/CLAUDE.md](.claude/CLAUDE.md)
- 게임 계획: `D:\dev\vaults\08_Ideas\GameDevPlan.md`
- 처음 설계(시계열): `D:\dev\vaults\05_Develop_AI_Agents\01_SetupAIAgents\00_Design.md`
- 진행 계획: [docs/plan.md](docs/plan.md)
- 스택 실행: `local-agent` 스킬, 서브에이전트: `local-llm-subagents` 스킬, 게임: `game-dev` 스킬, 기록: `work-log` 스킬
