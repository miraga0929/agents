# 로컬 개인 에이전트 시스템 구축 계획

목표: `llama.cpp` + Hermes Agent 기반 로컬 개인 AI 에이전트 시스템을 구축하고, TimesFM-3.0을 연동해 주가/시계열 데이터 분석에 활용한다. 설계 배경은 [00_Design.md](../../../vaults/05_Develop_AI_Agents/01_SetupAIAgents/00_Design.md) 참고.

## 0. 사전 준비: Python 가상환경 분리

현재 conda에 `base`, `pyenv`, `webui` 환경이 있고 다른 프로젝트가 이미 사용 중이므로, 이 프로젝트 전용 환경을 새로 만들어 격리한다.

```powershell
conda create -n agents python=3.11 -y
conda activate agents
```

- 이름은 `agents`로 통일 (프로젝트 디렉토리명과 일치시켜 혼동 방지).
- 이후 모든 pip 설치(TimesFM, llama-cpp-python 등)는 이 환경 안에서만 수행.
- Hermes Agent 자체는 공식 설치 스크립트가 **자체 venv를 별도로 격리 관리**하므로 (`~/.hermes/` 내부, uv 기반 Python 3.11), `agents` conda 환경과는 독립적으로 동작함 — 이 둘을 섞지 않는다.
  - conda `agents` 환경: TimesFM 실행, 데이터 분석/전처리 스크립트, llama.cpp Python 바인딩 테스트 등에 사용.
  - Hermes 자체 venv: Hermes 설치 스크립트가 알아서 관리하므로 손대지 않음.

## 1. 모델 다운로드

### 1-1. Qwen3.8-27B (GGUF, 메인 LLM)
- HuggingFace에서 양자화된 GGUF 파일 검색 (예: `Qwen3.8-27B-Instruct-GGUF`, bartowski/unsloth 등 커뮤니티 양자화 배포본).
- VRAM 48GB 기준 Q4_K_M ~ Q8_0 사이에서 선택 (여유 보고 Q5_K_M 또는 Q6_K 우선 고려).
- 저장 위치 제안: `D:\dev\project_agents\models\qwen3.8-27b\`
- `huggingface-cli download` 또는 `git lfs` 방식으로 다운로드 (대용량이므로 `huggingface-cli`가 재개 다운로드 지원되어 더 안전).

### 1-2. TimesFM-3.0
- `google/timesfm-3.0-pytorch` (HuggingFace, ~0.3B, PyTorch, safetensors).
- **라이선스 주의**: TimesFM Non-Commercial License v1.0 — 비상업적 개인 용도로만 사용 가능. 상업적 활용 계획이 있다면 별도 검토 필요.
- 저장 위치 제안: `D:\dev\project_agents\models\timesfm-3.0\`
- `agents` conda 환경에 `pip install timesfm`(또는 requirements에 명시된 패키지) + `torch` 설치.

## 2. llama.cpp 다운로드 및 서버 셋업

- 소스: https://github.com/ggml-org/llama.cpp
- Windows + NVIDIA 듀얼 GPU 환경이므로 CUDA 빌드(cuBLAS) 필요.
  - 공식 release의 사전빌드 CUDA 바이너리(`llama-*-bin-win-cuda-*.zip`)를 우선 사용해보고, 필요 시 소스 빌드로 전환.
- 실행 대상: `llama-server.exe` (OpenAI 호환 REST API 제공).
- Qwen3.8-27B GGUF를 로드해 `--n-gpu-layers` 등으로 듀얼 GPU에 오프로딩 설정, 컨텍스트 크기(최대 256k 중 실사용 범위) 결정.
- 설치 위치 제안: `D:\dev\project_agents\bin\llama.cpp\`
- 동작 확인: `curl http://localhost:8080/v1/chat/completions` 로 헬스체크.

## 3. Hermes Agent 다운로드 및 서버 셋업

- **결론: 공식 install 스크립트 사용 (repo 수동 clone 불필요)**
  - 공식 인스톨러가 repo clone, Python 3.11(uv), venv, 전역 `hermes` 명령, LLM 프로바이더 설정까지 한 번에 처리함.
  - Windows: PowerShell에서 `iex (irm https://hermes-agent.nousresearch.com/install.ps1)`
  - 설치 결과: 코드 `~/.hermes/hermes-agent/`, 데이터 `~/.hermes/`, 실행 바이너리 `~/.local/bin/hermes` (Windows는 경로 상이할 수 있으니 설치 로그로 확인).
  - 수동 clone은 인스톨러가 실패하거나 소스 수정이 필요할 때만 fallback으로 고려.
- 설정:
  - `hermes model` 명령으로 LLM 프로바이더를 llama.cpp의 로컬 OpenAI 호환 엔드포인트(`http://localhost:8080/v1`)로 지정.
  - `hermes config set` 으로 세부 옵션(컨텍스트 길이, 메모리 경로 등) 조정.
  - TimesFM 실행 함수와 뉴스/공시 스크래핑 도구를 Hermes 스킬(`SKILL.md`)로 등록해 툴 콜링 연결.

## 4. 통합 파이프라인 연결 (다음 단계, 상세 설계는 추후)

- TimesFM(정량) + Qwen3.8-27B 정성 분석 결과를 Hermes Agent가 종합하는 파이프라인 스크립트 작성.
- 우선순위는 1~3단계 완료 후 재정리.

## 진행 순서 요약

1. `conda create -n agents python=3.11` 로 격리 환경 생성
2. Qwen3.8-27B GGUF, TimesFM-3.0 가중치 다운로드
3. llama.cpp(CUDA 빌드) 설치 후 `llama-server`로 Qwen 모델 서빙 확인
4. Hermes Agent 공식 인스톨러 실행 → `hermes model`로 llama.cpp 엔드포인트 연결
5. TimesFM 실행 스크립트를 Hermes 스킬로 등록해 툴 콜링 연동 테스트
