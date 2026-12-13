---
name: local-agent
description: 로컬 AI 에이전트 스택(llama.cpp Qwen3.8-27B, llama.cpp Qwen4-35B-A3B, Strata Qwen3.8-Flash-Next, TimesFM, ComfyUI(이미지/Wan 2.2 영상 공용), Hermes 데스크톱 앱)을 config 로 선택해 시작·전환·종료·상태확인한다. "에이전트 실행/시작", "llama 켜줘", "qwen flash 켜줘", "ComfyUI 켜줘", "Wan 켜줘", "Hermes 띄워줘", "지금 뭐 떠 있어" 같은 요청에 사용한다. 종료 요청("꺼줘", "종료", "내려줘")이 오면 확인 없이 stop-agent.ps1 을 실행한다. D:\dev\project_agents\scripts\start-agent.ps1 / stop-agent.ps1 와 configs\*.json 을 쓴다.
---

# local-agent (`/local-agent`)

스킬 이름은 `local-agent`, 실제로 쓰는 스크립트는 `start-agent.ps1` / `stop-agent.ps1` 이다.

`D:\dev\project_agents\scripts\start-agent.ps1` 로 **config 한 개 = 지금 떠 있어야 할 전체 스택**을 띄운다. 이 스킬은 (1) 스크립트 사용법, (2) config 설명, (3) 사용자의 요청에 맞는 config 를 골라 실제로 실행하고 검증하는 절차를 담는다.

## 1. 사용자의 요청 → config

| 요청 | config | 뜨는 것 | 포트 |
|---|---|---|---|
| 27B 만 / 일반 에이전트 | `qwen27b` | llama.cpp Qwen3.8-27B + Hermes | 8080 |
| 27B + 시계열 예측 / 주가 분석 | `qwen27b-timesfm` (스크립트 기본값) | llama.cpp 27B + TimesFM-3.0 + Hermes | 8080, 8081 |
| Flash-Next / 빠른 모델 | `qwen-flash` | Strata Qwen3.8-Flash-Next IQ3_S + Hermes | 8090 |
| Qwen4 / 게임 개발 보조 / `qwen4-local` 서브에이전트용 | `qwen4-35b` | llama.cpp(b13026) Qwen4-35B-A3B Q4_K_M 단독 (Hermes 없음) | 8080 |
| Hermes 를 Qwen4 로 | `qwen4-35b-hermes` | `qwen4-35b` 와 같은 서버 + Hermes (Qwen4 로 도구 호출은 시험 단계) | 8080 |
| Qwen4 + 시계열 예측 / TimesFM MCP | `qwen4-35b-hermes-timesfm` | `qwen4-35b` 와 같은 서버 + TimesFM-3.0(REST + MCP) + Hermes | 8080, 8081 |
| ComfyUI / 이미지 생성 / 영상 생성 (Qwen-Image, Wan 2.2 모두) | `comfyui` | ComfyUI 단독 | 8188 |

목록은 항상 `-List` 로 다시 확인한다 (config 가 추가됐을 수 있다).

## 2. 실행 절차 (이 순서를 지킨다)

모든 명령은 PowerShell 로 실행한다. 스크립트는 절대경로로 부른다.

1. **계획 확인 (부작용 없음)**
   ```powershell
   & D:\dev\project_agents\scripts\start-agent.ps1 <config> -Plan
   ```
   `현재 실행 중` / `꺼짐` 과 `시작 전 종료 대상` 이 나온다. `-List` 는 config 목록만 보여준다.

2. **무엇이 종료되는지 사용자에게 알린다.** `start-agent.ps1` 은 시작 전에 **선택한 config 에 없는 LLM 백엔드와 서비스를 자동 종료**한다 (GPU 2장을 나눠 쓸 수 없다). 다른 구성이 떠 있는데 사용자가 "전환"을 명시하지 않았다면 먼저 확인한다. 사용자가 "X 켜줘"라고 명확히 말했으면 알리고 진행해도 된다.

3. **시작**
   ```powershell
   & D:\dev\project_agents\scripts\start-agent.ps1 <config>
   ```
   준비될 때까지 health 를 폴링하고 끝난다. 소요 시간 (실측): llama-server 약 12초, ComfyUI 10~30초, **Strata 약 80~120초** (첫 로딩). Bash/PowerShell 도구의 기본 timeout(2분)을 넘을 수 있으므로 Strata 는 `timeout` 을 길게(최대 600000ms) 주거나 백그라운드로 돌린다.

4. **검증** (스크립트의 "완료"만 믿지 말고 직접 확인한다)

   | 대상 | 확인 |
   |---|---|
   | llama-server | `Invoke-RestMethod http://127.0.0.1:8080/health` → `{"status":"ok"}`, `/v1/chat/completions` 로 한 문장 생성 |
   | Strata | `Invoke-RestMethod http://127.0.0.1:8090/v1/models` (모델 ID `qwen3.8-flash-next-iq3_s`), chat completion 한 번 |
   | TimesFM | `http://127.0.0.1:8081/health`. MCP 는 `& "$env:LOCALAPPDATA\hermes\bin\hermes.exe" mcp test timesfm` → 도구 2개 |
   | ComfyUI | `http://127.0.0.1:8188/system_stats` (UI 는 브라우저에서 같은 주소) |
   | Hermes | `Get-Process Hermes` 에 프로세스가 있어야 한다 |

5. **결과를 있는 그대로 보고한다.** 무엇이 떴고, 무엇이 종료됐고, 어떤 포트/주소인지. 검증하지 못한 것(예: Hermes 앱 창에서 실제 대화)은 못 했다고 쓴다.

## 3. 종료

**사용자가 종료를 요청하면("꺼줘", "종료", "내려줘", "stop" 등) 확인을 되묻지 말고 곧바로 `stop-agent.ps1` 을 실행한다.** 프로세스를 직접 `Stop-Process` 하거나 `taskkill` 하지 않는다 (Strata 는 자체 종료 명령을 거쳐야 하고, 서비스는 config 의 `match` 로 찾아야 한다).

```powershell
& D:\dev\project_agents\scripts\stop-agent.ps1                        # "전부 종료" / 대상 불명확
& D:\dev\project_agents\scripts\stop-agent.ps1 -Config qwen-flash     # 특정 구성만 ("flash 꺼줘", "ComfyUI 꺼줘")
```
- 대상이 특정되면 `-Config <이름>`, 아니면 인자 없이 실행한다. 어느 구성이 떠 있는지 모르겠으면 인자 없이 전부 종료한다.
- 실행 후 **종료를 확인한다**: 포트 8080/8081/8090/8188 에 listen 중인 프로세스가 없어야 하고, 남은 것이 있으면 그대로 보고한다.
  ```powershell
  Get-NetTCPConnection -State Listen -ErrorAction SilentlyContinue | Where-Object { $_.LocalPort -in 8080,8081,8090,8188 }
  ```
- **Hermes 데스크톱 앱은 `stop-agent.ps1` 이 닫지 않는다.** 사용자가 "전부 종료"처럼 앱까지 포함해 요청했을 때만 `Get-Process Hermes` 로 `CloseMainWindow()` 정상 종료를 시도하고, 남으면 사용자에게 알린 뒤 강제 종료한다. 서버만 꺼 달라는 요청이면 앱은 건드리지 않는다.
- 백그라운드 서버는 스크립트나 Hermes 를 닫아도 계속 살아 있다. 그래서 종료는 항상 `stop-agent.ps1` 로 한다.

## 4. config 설명

위치: `D:\dev\project_agents\configs\<이름>.json` (UTF-8 JSON, 주석 불가 → 메모는 `_note` 필드). 이름 대신 `.json` 파일 경로를 줘도 된다.

```jsonc
{
  "description": "한 줄 설명",
  "host": "127.0.0.1",
  "llm": {                       // 없으면 null (이미지 단독 구성)
    "backend": "llama",          // "llama" | "strata"
    ...
  },
  "services": [ ... ],           // 보조 서비스 (TimesFM, ComfyUI ...)
  "hermes": { "launch": true, "exe": "...", "config": "..." }
}
```

**`llm` – backend `llama`**: `server_exe`, `model_path`, `log_dir`, `port`, `context`(기본 65536), `ngl`(999), `extra_args`[], `model_name`(Hermes 에 넘길 이름 `qwen3.8-27b`), `health_timeout_sec`.
**`llm` – backend `strata`**: `data_dir`(Strata 설치 폴더 `D:\dev\project_agents\strata`), `family`, `model`(`iq3_s`), `model_dir`(모델 파일 폴더), `gpus`(`0,1`), `port`(8090), `context`(`64k`), `extra_args`, `model_name`(null 이면 `/v1/models` 에서 읽음), `health_timeout_sec`(900).

**`services[]`**: `name`, `kind`, `enabled`, `port`, `health_path`, `health_mode`(`status` = JSON 의 status 가 ok / `http` = 200), `health_timeout_sec`, `workdir`, `env{}`.
- `kind: "uvicorn"` (TimesFM): `python`, `module`(예 `timesfm_server:app`).
- `kind: "process"` (ComfyUI): `exe`, `args[]`, `match`(종료 때 프로세스를 찾는 **커맨드라인 조각**, 다른 config 의 서비스와 겹치지 않게). `enabled:false` 면 건너뛴다.

**`hermes`**: `launch`(true 면 서버 준비 후 Hermes 앱 실행). LLM 이 있는 config 는 실행 전에 Hermes 의 `model.base_url` / `model.default` (`%LOCALAPPDATA%\hermes\config.yaml`)를 그 LLM 에 맞게 자동으로 바꾼다.

**config 별 요약**
- `qwen27b`, `qwen27b-timesfm`: `D:\dev\project_agents\bin\llama.cpp\llama-server.exe`, 모델 `models\qwen3.8-27b\Qwen3.8-27B-UD-Q4_K_XL.gguf`, 컨텍스트 64K. TimesFM 은 `envs\agents\python.exe` + `services\timesfm_server.py`, 모델 `models\timesfm-3.0`.
- `qwen-flash`: Strata, 모델 `models\qwen3.8-flash-next-strata`. GPU 메모리와 RAM 을 거의 다 쓰므로(실측 GPU 22.7/24.6G, 23.5/24.6G, RAM 63/64G) **TimesFM 을 같이 띄우지 않는 단독 구성**이다.
- `qwen4-35b`: **별도 폴더의 새 llama.cpp** `D:\dev\project_agents\bin\llama.cpp-b13026\llama-server.exe` (기존 b10834 는 Qwen4 미지원), 모델 `models\qwen4-35b-a3b\Qwen4-35B-A3B-Q4_K_M-00001-of-00003.gguf`(3개 분할, 첫 파일만 지정), 컨텍스트 64K. Hermes 를 띄우지 않고 Hermes 설정도 바꾸지 않는다. 로그는 `bin\llama.cpp-b13026\server.err.log`. 실측(2026-12-06): 준비 21초, 생성 약 98 tok/s, VRAM 약 13.8G + 11.5G, 프로세스 RAM 약 25G(모델 일부 약 11G 가 CPU 쪽에 있음, 원인 미확인). Claude Code 서브에이전트 `qwen4-local` 이 `scripts\ask-local.ps1` 로 이 서버를 쓴다.
- `qwen4-35b-hermes-timesfm`: `qwen4-35b-hermes` 에 `qwen27b-timesfm` 의 timesfm 서비스를 더한 구성. 실측(2026-12-13): llama-server 24초, TimesFM 3초, TimesFM GPU 약 1.5G. Flash-Next 는 GPU·RAM 을 거의 다 써서 TimesFM 과 함께 띄우지 않는다.
- `comfyui`: ComfyUI(`D:\dev\project_agents\comfyui`, conda env `comfyui`) 하나. Qwen-Image 든 Wan 2.2 든 모델은 UI 의 템플릿/드롭다운에서 고른다 (config 가 고르지 않는다). 결과물은 `comfyui\output`. "Wan 으로 돌려줘" / "Qwen Image 로 돌려줘"도 이 config 를 켜고 UI 주소를 알려주면 된다.

## 5. 알아둘 것

- **GPU 배타성**: llama.cpp / Strata / ComfyUI 는 동시에 못 쓴다. config 전환 = 이전 것 종료 + 새 것 시작.
- **8080 을 쓰는 config 끼리 전환할 때는 먼저 `stop-agent.ps1` 을 실행한다.** `start-agent.ps1` 은 8080 에 건강한 llama-server 가 있으면 **어떤 모델인지 확인하지 않고 재사용한다** (`-Plan` 에도 "종료 대상 없음"으로 나온다). 예: 27B 가 떠 있는 상태에서 `qwen4-35b-hermes` 를 시작하면 27B 가 그대로 남고 Hermes 설정만 qwen4 로 바뀐다. 전환 후 `/props` 의 `model_path` 로 실제 모델을 확인한다. (2026-12-06 발견, 스크립트 수정 전까지의 규칙)
- **ComfyUI 는 GPU 한 장(cuda:0)만** 쓴다.
- **TimesFM MCP**: TimesFM 서버(8081)가 REST `/predict` 와 함께 MCP `http://127.0.0.1:8081/mcp` 를 제공한다. 도구는 `forecast`(숫자 목록), `forecast_csv`(CSV 경로, `data\`·`work\` 아래만). Hermes 는 `config.yaml` 의 `mcp_servers.timesfm` 으로, Claude Code 는 프로젝트 `.mcp.json` 으로 연결한다. TimesFM 이 떠 있는 config(`qwen27b-timesfm`, `qwen4-35b-hermes-timesfm`)에서만 쓸 수 있다. Hermes 는 시작할 때 MCP 서버에 연결하므로 TimesFM 이 먼저 떠 있어야 한다 (config 는 이 순서로 띄운다). TimesFM 을 나중에 켰다면 Hermes 에서 `/reload-mcp` 를 쓴다 (Hermes 문서 기준, 직접 확인은 안 함). 상세: `docs\timesfm_mcp_plan_20261213.md`.
- **라이선스**: Qwen-Image-2.1 은 `qwen-research`(연구/평가 목적만, 상업 이용 불가). Wan 2.2·Qwen3.8-27B 는 Apache-2.0, Qwen3.8-Flash-Next 는 `qwen-community-1.0`(내부 사용은 제약 적음). 수익화·외부 제공이 걸린 요청이면 사용자에게 먼저 알린다.
- **Hermes 앱은 `explorer.exe` 를 거쳐 실행된다.** VS Code 같은 Electron 앱 안의 셸에서 `Hermes.exe` 를 직접 실행하면 상속된 환경 때문에 곧바로 종료 코드 0 으로 끝나고 프로세스가 남지 않는다. 직접 `Start-Process Hermes.exe` 하지 않는다.
- **27B 컨텍스트 한도**: 과거 Hermes 로그에 `request (73804 tokens) exceeds the available context size (65536)` 오류가 있었다. 긴 작업에서 같은 오류가 나면 `qwen27b*.json` 의 `context` 를 올리는 것을 사용자와 상의한다 (VRAM/속도에 영향).
- Hermes 모델 설정을 바꾼 뒤에는 이미 떠 있는 Hermes 앱을 **완전히 종료했다 다시 실행**해야 반영된다 (스크립트가 경고를 낸다).
- **앱을 다시 열어도 기존 대화 세션은 그 세션을 만들 때의 모델을 계속 쓴다.** 모델을 바꾼 뒤에는 Hermes 에서 **새 세션**을 열어야 새 모델로 대화한다 (2026-12-06 확인: 27B → Qwen4 전환 후 기존 세션은 Qwen3.8, 새 세션은 Qwen4).
- **프로젝트 규칙**(`.claude\CLAUDE.md`): 모델/버전/설치 방식처럼 선택지가 있는 결정은 혼자 정하지 말고 사용자에게 묻는다. config 값(모델·컨텍스트·포트) 변경이 필요하면 제안만 하고 확인받는다.

## 6. 로그 위치 (실패했을 때)

| 대상 | 로그 |
|---|---|
| llama-server | `D:\dev\project_agents\bin\llama.cpp\server.err.log` (`server.out.log`) |
| Strata | `D:\dev\project_agents\strata\serve.out.log`, `serve.err.log` |
| TimesFM | `D:\dev\project_agents\services\timesfm.err.log` |
| ComfyUI | `D:\dev\project_agents\comfyui\comfyui.err.log` (과거 wan22 config 로 띄웠던 로그는 `comfyui-wan.*.log`), `...out.log` |
| Hermes | `%LOCALAPPDATA%\hermes\logs` (`desktop.log`, `agent.log`, `errors.log`) |

진행 중인 설치/다운로드 상황은 `status\progress.json` (progress-writer.ps1 이 기록, `agent-progress` mod 가 표시).

## 7. config 추가/수정

1. 가장 비슷한 config 를 복사해 `configs\<새이름>.json` 으로 저장하고 값만 바꾼다.
2. `start-agent.ps1 -List` 로 읽히는지 확인한다 (JSON 오류나 필수 필드 누락은 여기서 메시지로 나온다).
3. `start-agent.ps1 <새이름> -Plan` 으로 계획을 본다.
4. 서비스를 추가할 때 `name` 과 `match` 가 다른 config 의 서비스와 겹치지 않게 한다 (겹치면 한쪽을 종료할 때 다른 쪽이 같이 종료된다).
5. 모든 경로가 실제로 존재하는지 확인한 뒤 실제로 한 번 실행해 본다.
