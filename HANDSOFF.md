# HANDSOFF — project_agents

마지막 갱신: 2026-12-13 (TimesFM MCP — [timesfm_mcp_plan_20261213.md](docs/timesfm_mcp_plan_20261213.md)). 게임 관련 항목은 2026-12-06 23:28 기준 ([work_log_20261206_2240.md](docs/work_log_20261206_2240.md))

## 지금 상태

- 1단계(llama.cpp + Hermes) ✅, 2단계(로컬 모델 서브에이전트 `qwen4-local`) ✅, 3단계(오케스트레이션으로 게임·이미지·영상 만들기) 🔶 첫 시험 시작.
- 3단계 첫 시험: **Love2D 로 "화살표로 움직이는 사각형"(`games\hello-square-love2d\`)** 을 Claude 계획 + Qwen4 개발로 만드는 중. 계획은 로그 6절.
- 23:28 기준 GPU 스택은 아무것도 떠 있지 않다. hello-square 개발을 위해 `qwen4-35b` 를 켤 예정.
- Hermes 를 Qwen4 로 쓰는 config `qwen4-35b-hermes` 추가됨. Hermes 의 기본 모델은 아직 27B(`qwen27b`)로 본다.
- **TimesFM MCP 완료 (2026-12-13)**: TimesFM 서버(8081)에 `/mcp`(도구 `forecast`, `forecast_csv`) 추가. Hermes(`config.yaml` 의 `mcp_servers.timesfm`)와 Claude Code(`.mcp.json`)에 등록. Hermes(Qwen4)가 자연어 요청만으로 도구를 호출하는 것 확인. 새 config `qwen4-35b-hermes-timesfm`.
- 2026-12-13 기준 `qwen4-35b-hermes-timesfm` 이 **켜져 있다** (Qwen4 8080, TimesFM 8081, Hermes 앱). 사용자가 Hermes 앱에서 직접 시험하려고 그대로 둠.

## 최근 한 일

- TimesFM 을 MCP 로 연동 (conda `agents` 에 mcp 2.3.0 설치, 서버 구현, 단독 시험 14개 통과, Hermes 등록과 실제 시험) → [timesfm_mcp_plan_20261213.md](docs/timesfm_mcp_plan_20261213.md)
- 스택 실행 점검, `qwen4-35b-hermes` 추가와 도구 호출 시험, 엔진 비교·결정 → [work_log_20261206_2240.md](docs/work_log_20261206_2240.md) 5~6절
- 저장소 구조 변경, 프로젝트 목적 변경, GameDevPlan 검토, 기록 규칙 → 같은 로그 1~4절
- Qwen4 설치와 비교 테스트 → [work_log_20261206_0000.md](docs/work_log_20261206_0000.md)

## 다음 할 일

- [ ] Claude Code 에서 TimesFM MCP 호출 시험: Claude Code 재시작 → `.mcp.json` 의 `timesfm` 승인 → `forecast_csv` 로 `work\timesfm_mcp_test\sample.csv` 예측, Hermes 결과와 비교
- [ ] hello-square (Love2D): Love2D 11.5 설치(`bin\love-11.5\`) → Claude 설계 → `qwen4-local` 이 `main.lua` 작성 → `--selftest` 검증 → 사용자가 직접 실행
- [ ] `docs\plan.md` 를 새 목적(3단계) 기준으로 정리
- [ ] `agent-progress` mod 가 옛 경로(`agents\status\progress.json`)를 쓰는지 확인
- [ ] GitHub `pskills` 저장소 보관 처리, 문제 없으면 `D:\dev\_backup\project_agents_git_20261206\` 삭제
- [ ] `local-agent` 스킬의 "ComfyUI 는 GPU 한 장(cuda:0)만" 문구 수정 (실제로는 두 장)
- [ ] 개선 과제: Qwen4 의 CPU 쪽 약 11G 원인, `--api-key` 적용 여부

## 정할 것 (사용자 결정 필요)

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

## 참고 문서

- 프로젝트 규칙과 목적: [.claude/CLAUDE.md](.claude/CLAUDE.md)
- 게임 계획: `D:\dev\vaults\08_Ideas\GameDevPlan.md`
- 처음 설계(시계열): `D:\dev\vaults\05_Develop_AI_Agents\01_SetupAIAgents\00_Design.md`
- 진행 계획: [docs/plan.md](docs/plan.md)
- 스택 실행: `local-agent` 스킬, 서브에이전트: `local-llm-subagents` 스킬, 기록: `work-log` 스킬
