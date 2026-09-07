<#
.SYNOPSIS
    llama.cpp(Qwen3.8-27B) + TimesFM-3.0 백엔드를 서빙하고, 준비되면 Hermes Agent 데스크톱 앱을 실행한다.

.DESCRIPTION
    1. llama-server(Qwen3.8-27B, :8080)와 TimesFM 서버(:8081)가 이미 떠 있는지 각각 확인한다.
       - 응답하면 재사용하고, 응답하지 않으면 숨겨진 백그라운드 프로세스로 새로 띄운다.
    2. 각 서버의 /health 엔드포인트를 폴링해 준비될 때까지 기다린다.
    3. 둘 다 준비되면 Hermes 데스크톱 앱(Electron, Hermes.exe)을 실행한다.
       Hermes는 대화 중 필요하면 스킬을 통해 TimesFM 서버(:8081/predict)를 호출해
       시계열 예측 결과를 받아오고, Qwen3.8-27B가 이를 종합해 리포트를 작성한다.

    이 스크립트를 닫아도(또는 데스크톱 앱을 닫아도) 두 백엔드 서버는 계속 백그라운드에서 실행된다.
    완전히 내리려면 stop-agent.ps1 을 사용한다.

    데스크톱 앱은 최초 1회 `hermes desktop --build-only` 로 미리 빌드해둬야 한다
    (npm install + Electron 패키징, 수 분 소요). 이후에는 빌드된 Hermes.exe를 바로 실행한다.
#>

[CmdletBinding()]
param(
    # llama.cpp (Qwen3.8-27B)
    [string]$ModelPath = "D:\dev\project_agents\models\qwen3.8-27b\Qwen3.8-27B-UD-Q4_K_XL.gguf",
    [string]$LlamaServerExe = "D:\dev\project_agents\bin\llama.cpp\llama-server.exe",
    [string]$LlamaLogDir = "D:\dev\project_agents\bin\llama.cpp",
    [int]$LlamaPort = 8080,
    [int]$ContextSize = 65536,

    # TimesFM-3.0
    [string]$TimesFmModelPath = "D:\dev\project_agents\models\timesfm-3.0",
    [string]$TimesFmPython = "C:\Users\paul7\.conda\envs\agents\python.exe",
    [string]$TimesFmServiceDir = "D:\dev\project_agents\agents\services",
    [int]$TimesFmPort = 8081,

    # Hermes
    [string]$HermesDesktopExe = "$env:LOCALAPPDATA\hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe",

    [string]$HostAddr = "127.0.0.1",
    [int]$HealthTimeoutSec = 180
)

$ErrorActionPreference = "Stop"

function Test-Healthy([string]$Url) {
    try {
        $resp = Invoke-RestMethod -Uri $Url -TimeoutSec 3 -ErrorAction Stop
        return ($resp.status -eq "ok")
    } catch {
        return $false
    }
}

function Wait-Healthy([string]$Name, [string]$Url, [string]$ErrLogForHint) {
    Write-Host "[start-agent] $Name 준비를 기다리는 중 (최대 ${HealthTimeoutSec}초)..." -ForegroundColor Cyan
    $elapsed = 0
    $intervalSec = 3
    while (-not (Test-Healthy $Url)) {
        Start-Sleep -Seconds $intervalSec
        $elapsed += $intervalSec
        if ($elapsed -ge $HealthTimeoutSec) {
            if ($ErrLogForHint) { Write-Host "[start-agent] 로그 확인: $ErrLogForHint" -ForegroundColor Yellow }
            throw "$Name 가 ${HealthTimeoutSec}초 안에 준비되지 않았습니다."
        }
    }
    Write-Host "[start-agent] $Name 준비 완료 ($elapsed 초 소요)." -ForegroundColor Green
}

# 1. llama-server (Qwen3.8-27B) 확인/기동
$llamaHealthUrl = "http://${HostAddr}:${LlamaPort}/health"
if (Test-Healthy $llamaHealthUrl) {
    Write-Host "[start-agent] llama-server가 이미 $llamaHealthUrl 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
} else {
    if (-not (Test-Path $LlamaServerExe)) { throw "llama-server.exe를 찾을 수 없습니다: $LlamaServerExe" }
    if (-not (Test-Path $ModelPath)) { throw "모델 파일을 찾을 수 없습니다: $ModelPath" }

    Write-Host "[start-agent] llama-server를 백그라운드로 시작합니다..." -ForegroundColor Cyan
    $llamaErrLog = Join-Path $LlamaLogDir "server.err.log"

    Start-Process -FilePath $LlamaServerExe `
        -ArgumentList @(
            "-m", $ModelPath,
            "-c", $ContextSize,
            "-ngl", "999",
            "--host", $HostAddr,
            "--port", $LlamaPort
        ) `
        -RedirectStandardOutput (Join-Path $LlamaLogDir "server.out.log") `
        -RedirectStandardError $llamaErrLog `
        -WindowStyle Hidden | Out-Null

    Wait-Healthy "llama-server" $llamaHealthUrl $llamaErrLog
}

# 2. TimesFM 서버 확인/기동
$timesfmHealthUrl = "http://${HostAddr}:${TimesFmPort}/health"
if (Test-Healthy $timesfmHealthUrl) {
    Write-Host "[start-agent] TimesFM 서버가 이미 $timesfmHealthUrl 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
} else {
    if (-not (Test-Path $TimesFmPython)) { throw "TimesFM용 python.exe를 찾을 수 없습니다: $TimesFmPython" }
    if (-not (Test-Path $TimesFmModelPath)) { throw "TimesFM 모델 경로를 찾을 수 없습니다: $TimesFmModelPath" }

    Write-Host "[start-agent] TimesFM 서버를 백그라운드로 시작합니다..." -ForegroundColor Cyan
    $timesfmErrLog = Join-Path $TimesFmServiceDir "timesfm.err.log"

    $prevModelPath = $env:TIMESFM_MODEL_PATH
    $env:TIMESFM_MODEL_PATH = $TimesFmModelPath
    try {
        Start-Process -FilePath $TimesFmPython `
            -ArgumentList @("-m", "uvicorn", "timesfm_server:app", "--host", $HostAddr, "--port", $TimesFmPort) `
            -WorkingDirectory $TimesFmServiceDir `
            -RedirectStandardOutput (Join-Path $TimesFmServiceDir "timesfm.out.log") `
            -RedirectStandardError $timesfmErrLog `
            -WindowStyle Hidden | Out-Null
    } finally {
        $env:TIMESFM_MODEL_PATH = $prevModelPath
    }

    Wait-Healthy "TimesFM 서버" $timesfmHealthUrl $timesfmErrLog
}

# 3. Hermes 데스크톱 앱 실행
if (-not (Test-Path $HermesDesktopExe)) {
    throw "Hermes.exe를 찾을 수 없습니다: $HermesDesktopExe`n먼저 'hermes desktop --build-only' 로 데스크톱 앱을 빌드하세요."
}

Write-Host "[start-agent] Hermes 데스크톱 앱을 실행합니다..." -ForegroundColor Cyan
Start-Process -FilePath $HermesDesktopExe
