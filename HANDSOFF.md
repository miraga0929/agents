# HANDSOFF — project_agents

마지막 갱신: 2026-12-06 22:40 ([work_log_20261206_2240.md](docs/work_log_20261206_2240.md))

## 지금 상태

- 1단계(llama.cpp + Hermes) ✅, 2단계(로컬 모델 서브에이전트 `qwen4-local`) ✅, 3단계(오케스트레이션으로 게임·이미지·영상 만들기) ⬜ 시작 전.
- git 루트가 `D:\dev\project_agents` 로 바뀌었다(`agents\` 폴더 없음). GitHub(`miraga0929/agents`)에 push 완료.
- 작업 로그 파일명은 모두 `work_log_<YYYYMMDD>_<HHMM>.md` 형식이다(예전 로그는 `_0000`).
- 마지막 확인 시점(22:40)에 llama-server(Qwen4, config `qwen4-35b`, 포트 8080)가 떠 있었다.

## 최근 한 일

- 저장소 구조 변경, 프로젝트 목적 변경, GameDevPlan 검토, 기록 규칙 추가 → [work_log_20261206_2240.md](docs/work_log_20261206_2240.md)
- Qwen4-35B-A3B 설치, `qwen4-local` 연결, Qwen3.8-27B 와 비교 테스트 → [work_log_20261206_0000.md](docs/work_log_20261206_0000.md)

## 다음 할 일

- [ ] `docs\plan.md` 를 새 목적(3단계) 기준으로 정리
- [ ] 게임 저장소 만들기와 엔진 환경 준비 (아래 "정할 것" 결정 후, GameDevPlan 0단계)
- [ ] `agent-progress` mod 가 옛 경로(`agents\status\progress.json`)를 쓰는지 확인
- [ ] GitHub `pskills` 저장소 보관 처리, 문제 없으면 `D:\dev\_backup\project_agents_git_20261206\` 삭제
- [ ] 개선 과제: Qwen4 의 CPU 쪽 약 11G 원인, `--api-key` 적용 여부

## 정할 것 (사용자 결정 필요)

- 게임 코드를 어디에 둘까? 추천: 별도 저장소(예: `D:\dev\<게임이름>`), `project_agents` 는 모델 환경·서브에이전트·스킬만.
- 엔진: Phaser + TypeScript 와 Love2D 중 무엇? 추천: Phaser (AI 가 잘 짜는 언어, 브라우저 링크로 아이들에게 바로 테스트).
- Wan 2.2 영상의 용도: 게임 예고편·홍보용인가, 게임과 별개 목표인가?
- `GameDevPlan.md` 의 보조 개발 모델을 Qwen3.8 → Qwen4 로 고쳐도 되나? (vault 는 허락 없이 고치지 않음)
- `.claude\CLAUDE.md` 에 남긴 "시계열 분석은 지금의 주 목표가 아니다" 표현을 유지할까, 완전히 뺄까?

## 주의할 점

- 오케스트레이션 원칙 (GameDevPlan 에서 가져옴):
  - 구조와 데이터 형식은 Claude 한 곳에서만 정한다. 서브에이전트는 그 틀 안의 내용만 채우고, 같은 파일을 여러 모델이 번갈아 고치지 않게 한다.
  - 서브에이전트 결과는 메인 세션이 검증한 뒤 반영하고 자주 커밋한다.
  - 그림은 그림체를 먼저 고정하고(기준 이미지 또는 LoRA) 그 뒤에 대량으로 만든다.
  - 어떤 결과물을 어느 모델로 만들었는지 기록해 둔다(스팀 AI 고지 대비, Claude 제안).
- `docs\plan.md` 는 아직 시계열 분석 기준이라 "다음 단계"가 현재 목표와 다르다. 다음 할 일은 이 파일 기준으로 본다.
- GPU 스택(LLM 서버, ComfyUI)이 이미 떠 있으면 새로 띄우기 전에 사용자에게 묻는다.
- 커밋 메시지에 `Co-Authored-By` 줄을 넣지 않는다.

## 참고 문서

- 프로젝트 규칙과 목적: [.claude/CLAUDE.md](.claude/CLAUDE.md)
- 게임 계획: `D:\dev\vaults\08_Ideas\GameDevPlan.md`
- 처음 설계(시계열): `D:\dev\vaults\05_Develop_AI_Agents\01_SetupAIAgents\00_Design.md`
- 진행 계획: [docs/plan.md](docs/plan.md)
- 스택 실행: `local-agent` 스킬, 서브에이전트: `local-llm-subagents` 스킬, 기록: `work-log` 스킬
