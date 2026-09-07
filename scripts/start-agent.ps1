<#
.SYNOPSIS
    llama.cpp(llama-server)로 Qwen3.8-27B를 서빙하고, 준비되면 Hermes Agent 대화형 채팅을 시작한다.

.DESCRIPTION
    1. llama-server가 이미 http://127.0.0.1:8080 에서 응답하는지 확인한다.
       - 응답하면 재사용하고, 응답하지 않으면 숨겨진 백그라운드 프로세스로 새로 띄운다.
    2. /health 엔드포인트를 폴링해 모델 로드가 끝날 때까지 기다린다.
    3. 준비되면 hermes 대화형 chat을 포그라운드로 실행한다 (Ctrl+C 또는 /exit로 종료).

    이 스크립트를 닫아도 llama-server는 계속 백그라운드에서 실행된다.
    서버를 완전히 내리려면 stop-agent.ps1 을 사용한다.
#>

[CmdletBinding()]
param(
    [string]$ModelPath = "D:\dev\project_agents\models\qwen3.8-27b\Qwen3.8-27B-UD-Q4_K_XL.gguf",
    [string]$LlamaServerExe = "D:\dev\project_agents\bin\llama.cpp\llama-server.exe",
    [string]$HermesExe = "$env:LOCALAPPDATA\hermes\bin\hermes.exe",
    [string]$LogDir = "D:\dev\project_agents\bin\llama.cpp",
    [string]$HostAddr = "127.0.0.1",
    [int]$Port = 8080,
    [int]$ContextSize = 65536,
    [int]$HealthTimeoutSec = 180
)

$ErrorActionPreference = "Stop"
$healthUrl = "http://${HostAddr}:${Port}/health"

function Test-ServerHealthy {
    try {
        $resp = Invoke-RestMethod -Uri $healthUrl -TimeoutSec 3 -ErrorAction Stop
        return ($resp.status -eq "ok")
    } catch {
        return $false
    }
}

# 1. 서버 확인/기동
if (Test-ServerHealthy) {
    Write-Host "[start-agent] llama-server가 이미 $healthUrl 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
} else {
    if (-not (Test-Path $LlamaServerExe)) {
        throw "llama-server.exe를 찾을 수 없습니다: $LlamaServerExe"
    }
    if (-not (Test-Path $ModelPath)) {
        throw "모델 파일을 찾을 수 없습니다: $ModelPath"
    }

    Write-Host "[start-agent] llama-server를 백그라운드로 시작합니다..." -ForegroundColor Cyan
    $outLog = Join-Path $LogDir "server.out.log"
    $errLog = Join-Path $LogDir "server.err.log"

    Start-Process -FilePath $LlamaServerExe `
        -ArgumentList @(
            "-m", $ModelPath,
            "-c", $ContextSize,
            "-ngl", "999",
            "--host", $HostAddr,
            "--port", $Port
        ) `
        -RedirectStandardOutput $outLog `
        -RedirectStandardError $errLog `
        -WindowStyle Hidden | Out-Null

    # 2. /health 폴링
    Write-Host "[start-agent] 모델 로드를 기다리는 중 (최대 ${HealthTimeoutSec}초)..." -ForegroundColor Cyan
    $elapsed = 0
    $intervalSec = 3
    while (-not (Test-ServerHealthy)) {
        Start-Sleep -Seconds $intervalSec
        $elapsed += $intervalSec
        if ($elapsed -ge $HealthTimeoutSec) {
            Write-Host "[start-agent] 로그 확인: $errLog" -ForegroundColor Yellow
            throw "llama-server가 ${HealthTimeoutSec}초 안에 준비되지 않았습니다."
        }
    }
    Write-Host "[start-agent] llama-server 준비 완료 ($elapsed 초 소요)." -ForegroundColor Green
}

# 3. Hermes 대화형 chat 실행
if (-not (Test-Path $HermesExe)) {
    throw "hermes.exe를 찾을 수 없습니다: $HermesExe"
}

Write-Host "[start-agent] Hermes Agent를 시작합니다. (종료: Ctrl+C 또는 /exit)" -ForegroundColor Cyan
& $HermesExe
