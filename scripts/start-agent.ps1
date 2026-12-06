<#
.SYNOPSIS
    agents\configs\<이름>.json 에 정의된 구성(LLM 백엔드 + 보조 서비스 + Hermes)을 띄운다.

.DESCRIPTION
    config 한 개가 "지금 떠 있어야 할 전체 스택"이다.
      - llm.backend = llama  : llama.cpp llama-server (Qwen3.8-27B 등)
      - llm.backend = strata : Strata (Qwen3.8-Flash-Next)
      - llm = null           : LLM 없음 (이미지 단독 구성 등)
      - services[]           : TimesFM(uvicorn), ComfyUI(process) 같은 보조 서비스
      - hermes.launch        : true 면 준비 후 Hermes 데스크톱 앱을 실행

    LLM 백엔드와 이미지 모델은 GPU 2장을 나눠 쓸 수 없으므로 동시에 띄우지 않는다.
    시작 전에, 선택한 config 에 없는 LLM 백엔드와 서비스는 먼저 종료한다.

    각 서버는 이미 응답하면 재사용하고, 아니면 숨겨진 백그라운드 프로세스로 새로 띄운 뒤
    health 엔드포인트를 폴링해 준비될 때까지 기다린다.
    이 스크립트를 닫아도(또는 Hermes 를 닫아도) 서버는 계속 실행된다. 내릴 때는 stop-agent.ps1.

    Hermes 데스크톱 앱은 최초 1회 `hermes desktop --build-only` 로 미리 빌드해둬야 한다.

.EXAMPLE
    .\start-agent.ps1 -List                       # 사용 가능한 config 목록
    .\start-agent.ps1                             # 기본값 qwen27b-timesfm
    .\start-agent.ps1 qwen-flash                  # Qwen3.8-Flash-Next(Strata) + Hermes
    .\start-agent.ps1 qwen27b -Plan               # 실행하지 않고 계획과 현재 상태만 출력
    .\start-agent.ps1 D:\my\custom.json           # 경로로 직접 지정
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [string]$Config = "qwen27b-timesfm",
    [switch]$List,
    [switch]$Plan
)

$ErrorActionPreference = "Stop"
. (Join-Path $PSScriptRoot "agent-common.ps1")

function Wait-Healthy([string]$Name, [string]$Url, [string]$LogHint, [int]$TimeoutSec, [string]$Mode = "status", $Proc = $null) {
    Write-Host "[start-agent] $Name 준비를 기다리는 중 (최대 ${TimeoutSec}초)..." -ForegroundColor Cyan
    $elapsed = 0
    $intervalSec = 3
    while (-not (Test-Healthy $Url $Mode)) {
        # 시작 명령이 실패 코드로 이미 끝났다면 더 기다리지 않는다
        if ($Proc -and $Proc.HasExited -and $Proc.ExitCode -ne 0) {
            if ($LogHint) { Write-Host "[start-agent] 로그 확인: $LogHint" -ForegroundColor Yellow }
            throw "$Name 시작 명령이 종료 코드 $($Proc.ExitCode) 로 끝났습니다."
        }
        Start-Sleep -Seconds $intervalSec
        $elapsed += $intervalSec
        if ($elapsed -ge $TimeoutSec) {
            if ($LogHint) { Write-Host "[start-agent] 로그 확인: $LogHint" -ForegroundColor Yellow }
            throw "$Name 가 ${TimeoutSec}초 안에 준비되지 않았습니다."
        }
    }
    Write-Host "[start-agent] $Name 준비 완료 ($elapsed 초 소요)." -ForegroundColor Green
}

# 환경변수를 잠시 바꿔 Start-Process 를 실행하고 원복한다
function Start-WithEnv([hashtable]$EnvVars, [scriptblock]$Action) {
    $prev = @{}
    foreach ($k in $EnvVars.Keys) { $prev[$k] = [Environment]::GetEnvironmentVariable($k, "Process"); [Environment]::SetEnvironmentVariable($k, $EnvVars[$k], "Process") }
    try { & $Action } finally {
        foreach ($k in $prev.Keys) { [Environment]::SetEnvironmentVariable($k, $prev[$k], "Process") }
    }
}

function Start-LlamaBackend($Llm, [string]$HostAddr) {
    $port = [int]$Llm.port
    $url = "http://${HostAddr}:${port}/health"
    if (Test-Healthy $url) {
        Write-Host "[start-agent] llama-server가 이미 $url 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
        return
    }
    $exe = Expand-AgentPath $Llm.server_exe
    $model = Expand-AgentPath $Llm.model_path
    $logDir = Expand-AgentPath (Get-Prop $Llm "log_dir" (Split-Path $exe -Parent))
    if (-not (Test-Path $exe)) { throw "llama-server.exe를 찾을 수 없습니다: $exe" }
    if (-not (Test-Path $model)) { throw "모델 파일을 찾을 수 없습니다: $model" }

    Write-Host "[start-agent] llama-server를 백그라운드로 시작합니다 ($(Split-Path $model -Leaf))..." -ForegroundColor Cyan
    $errLog = Join-Path $logDir "server.err.log"
    $argList = @("-m", $model, "-c", [string](Get-Prop $Llm "context" 65536), "-ngl", [string](Get-Prop $Llm "ngl" 999),
              "--host", $HostAddr, "--port", [string]$port) + @(Get-Prop $Llm "extra_args" @() | ForEach-Object { [string]$_ })
    Start-Process -FilePath $exe -ArgumentList $argList `
        -RedirectStandardOutput (Join-Path $logDir "server.out.log") -RedirectStandardError $errLog `
        -WindowStyle Hidden | Out-Null
    Wait-Healthy "llama-server" $url $errLog ([int](Get-Prop $Llm "health_timeout_sec" 180))
}

function Start-StrataBackend($Llm, [string]$HostAddr) {
    $port = [int]$Llm.port
    $url = "http://${HostAddr}:${port}/v1/models"
    if (Test-Healthy $url "http") {
        Write-Host "[start-agent] Strata가 이미 $url 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
        return
    }
    $dataDir = Expand-AgentPath $Llm.data_dir
    $exe = Join-Path $dataDir "terminal\current\bin\strata.cmd"
    $modelDir = Expand-AgentPath $Llm.model_dir
    if (-not (Test-Path $exe)) { throw "Strata를 찾을 수 없습니다: $exe" }
    if (-not (Test-Path $modelDir)) { throw "Strata 모델 폴더를 찾을 수 없습니다: $modelDir" }

    Write-Host "[start-agent] Strata($($Llm.model))를 백그라운드로 시작합니다..." -ForegroundColor Cyan
    $outLog = Join-Path $dataDir "serve.out.log"
    $errLog = Join-Path $dataDir "serve.err.log"
    $argList = @("launch", "--family", [string](Get-Prop $Llm "family" "qwen"), "--model", [string]$Llm.model,
              "--data-dir", $modelDir, "--gpu", [string](Get-Prop $Llm "gpus" "0,1"), "--port", [string]$port,
              "--context", [string](Get-Prop $Llm "context" "64k"), "--access", "local", "--no-tui", "--yes") +
            @(Get-Prop $Llm "extra_args" @() | ForEach-Object { [string]$_ })

    $envVars = @{ STRATA_DATA_DIR = $dataDir; Path = "$env:Path;$env:SystemRoot\System32" }
    $proc = $null
    Start-WithEnv $envVars {
        $script:strataProc = Start-Process -FilePath $exe -ArgumentList $argList `
            -RedirectStandardOutput $outLog -RedirectStandardError $errLog -WindowStyle Hidden -PassThru
    }
    Wait-Healthy "Strata" $url $outLog ([int](Get-Prop $Llm "health_timeout_sec" 900)) "http" $script:strataProc
}

function Start-AgentService($Svc, [string]$HostAddr) {
    if (-not (Get-Prop $Svc "enabled" $true)) {
        Write-Host "[start-agent] 서비스 '$($Svc.name)' 는 enabled=false 라 건너뜁니다." -ForegroundColor Yellow
        return
    }
    $url = "http://${HostAddr}:$($Svc.port)$(Get-Prop $Svc 'health_path' '/health')"
    $mode = Get-Prop $Svc "health_mode" "status"
    if (Test-Healthy $url $mode) {
        Write-Host "[start-agent] $($Svc.name) 서비스가 이미 $url 에서 실행 중입니다. 재사용합니다." -ForegroundColor Cyan
        return
    }

    $kind = Get-Prop $Svc "kind" "uvicorn"
    $workdir = Expand-AgentPath (Get-Prop $Svc "workdir" $PSScriptRoot)
    if ($kind -eq "uvicorn") {
        $exe = Expand-AgentPath $Svc.python
        $argList = @("-m", "uvicorn", [string]$Svc.module, "--host", $HostAddr, "--port", [string]$Svc.port)
    } else {
        $exe = Expand-AgentPath $Svc.exe
        $argList = @(Get-Prop $Svc "args" @() | ForEach-Object { [string]$_ })
    }
    if (-not (Test-Path $exe)) { throw "서비스 '$($Svc.name)' 실행 파일을 찾을 수 없습니다: $exe" }
    if (-not (Test-Path $workdir)) { throw "서비스 '$($Svc.name)' 작업 폴더를 찾을 수 없습니다: $workdir" }

    $envVars = @{}
    $envProps = Get-Prop $Svc "env"
    if ($envProps) { foreach ($p in $envProps.PSObject.Properties) { $envVars[$p.Name] = Expand-AgentPath $p.Value } }
    if ($envVars.ContainsKey("TIMESFM_MODEL_PATH") -and -not (Test-Path $envVars["TIMESFM_MODEL_PATH"])) {
        throw "TimesFM 모델 경로를 찾을 수 없습니다: $($envVars['TIMESFM_MODEL_PATH'])"
    }

    Write-Host "[start-agent] $($Svc.name) 서비스를 백그라운드로 시작합니다..." -ForegroundColor Cyan
    $outLog = Join-Path $workdir "$($Svc.name).out.log"
    $errLog = Join-Path $workdir "$($Svc.name).err.log"
    Start-WithEnv $envVars {
        Start-Process -FilePath $exe -ArgumentList $argList -WorkingDirectory $workdir `
            -RedirectStandardOutput $outLog -RedirectStandardError $errLog -WindowStyle Hidden | Out-Null
    }
    Wait-Healthy "$($Svc.name) 서비스" $url $errLog ([int](Get-Prop $Svc "health_timeout_sec" 180)) $mode
}

# ---------------------------------------------------------------- main

if ($List) {
    foreach ($n in Get-ConfigNames) {
        $c = Get-AgentConfig $n
        "{0,-18} {1}" -f $n, (Get-Prop $c "description" "")
    }
    return
}

$cfg = Get-AgentConfig $Config
$HostAddr = Get-Prop $cfg "host" "127.0.0.1"
$llm = Get-Prop $cfg "llm"
$backend = Get-Prop $llm "backend"
$services = @(Get-Prop $cfg "services" @())
$wantedServiceNames = @($services | Where-Object { Get-Prop $_ "enabled" $true } | ForEach-Object { $_.name })
$hermes = Get-Prop $cfg "hermes"
$launchHermes = [bool](Get-Prop $hermes "launch" $false)

if ($Plan) {
    Write-Host "config : $($cfg._name)  ($($cfg._path))"
    Write-Host "설명   : $(Get-Prop $cfg 'description' '')"
    if ($backend) {
        $p = [int]$llm.port
        $up = if ($backend -eq "llama") { Test-Healthy "http://${HostAddr}:${p}/health" } else { Test-Healthy "http://${HostAddr}:${p}/v1/models" "http" }
        Write-Host "LLM    : $backend :$p  (현재 $(if ($up) { '실행 중' } else { '꺼짐' }))"
    } else { Write-Host "LLM    : 없음" }
    foreach ($s in $services) {
        $en = Get-Prop $s "enabled" $true
        $up = Test-Healthy "http://${HostAddr}:$($s.port)$(Get-Prop $s 'health_path' '/health')" (Get-Prop $s "health_mode" "status")
        Write-Host ("서비스 : {0} :{1}  enabled={2}  (현재 {3})" -f $s.name, $s.port, $en, $(if ($up) { '실행 중' } else { '꺼짐' }))
    }
    Write-Host "Hermes : launch=$launchHermes"
    $others = @()
    if ($backend -ne "llama" -and (Get-Process -Name llama-server -ErrorAction SilentlyContinue)) { $others += "llama-server" }
    foreach ($s in Get-KnownServices) {
        if ($s.name -notin $wantedServiceNames) {
            $probe = Test-Healthy "http://${HostAddr}:$($s.port)$(Get-Prop $s 'health_path' '/health')" (Get-Prop $s "health_mode" "status")
            if ($probe) { $others += $s.name }
        }
    }
    Write-Host "시작 전 종료 대상: $(if ($others) { $others -join ', ' } else { '(없음 확인됨; Strata 는 시작 시 점검)' })"
    return
}

Write-Host "[start-agent] config: $($cfg._name) - $(Get-Prop $cfg 'description' '')" -ForegroundColor Cyan

# 1. 이 config 에 없는 것 정리 (GPU 충돌 방지)
$stoppedAny = $false
if ($backend -ne "llama") { if (Stop-LlamaServer) { $stoppedAny = $true } }
if ($backend -ne "strata") { foreach ($d in Get-KnownStrataDirs) { if (Stop-StrataServer $d) { $stoppedAny = $true } } }
foreach ($s in Get-KnownServices) {
    if ($s.name -notin $wantedServiceNames) { if (Stop-AgentService $s) { $stoppedAny = $true } }
}
if ($stoppedAny) {
    Write-Host "[start-agent] 이 config 에 없는 구성 요소를 종료했습니다." -ForegroundColor Yellow
    Start-Sleep -Seconds 3
}

# 2. LLM 백엔드
$llmBaseUrl = $null
$llmModelName = $null
if ($backend -eq "llama") {
    Start-LlamaBackend $llm $HostAddr
    $llmBaseUrl = "http://${HostAddr}:$($llm.port)/v1"
    $llmModelName = Get-Prop $llm "model_name" "qwen3.8-27b"
} elseif ($backend -eq "strata") {
    Start-StrataBackend $llm $HostAddr
    $llmBaseUrl = "http://${HostAddr}:$($llm.port)/v1"
    $llmModelName = Get-Prop $llm "model_name"
    if (-not $llmModelName) {
        # Strata 가 실제로 서빙하는 모델 ID 를 읽어 Hermes 에 넘긴다
        try {
            $models = Invoke-RestMethod -Uri "$llmBaseUrl/models" -TimeoutSec 5
            if ($models.data -and $models.data[0].id) { $llmModelName = $models.data[0].id }
        } catch { }
        if (-not $llmModelName) { $llmModelName = "qwen3.8-flash-next" }
    }
} else {
    Write-Host "[start-agent] 이 config 에는 LLM 이 없습니다." -ForegroundColor Yellow
}

# 3. 보조 서비스
foreach ($s in $services) { Start-AgentService $s $HostAddr }

# 4. Hermes
if ($launchHermes) {
    $hermesExe = Expand-AgentPath (Get-Prop $hermes "exe" "$env:LOCALAPPDATA\hermes\hermes-agent\apps\desktop\release\win-unpacked\Hermes.exe")
    $hermesCfg = Expand-AgentPath (Get-Prop $hermes "config" "$env:LOCALAPPDATA\hermes\config.yaml")
    if (-not (Test-Path $hermesExe)) {
        throw "Hermes.exe를 찾을 수 없습니다: $hermesExe`n먼저 'hermes desktop --build-only' 로 데스크톱 앱을 빌드하세요."
    }

    $configChanged = $false
    if ($llmBaseUrl) {
        $configChanged = Set-HermesModel $hermesCfg $llmBaseUrl $llmModelName
    } else {
        Write-Host "[start-agent] 주의: LLM 이 없는 config 인데 hermes.launch=true 입니다. Hermes 모델 설정은 바꾸지 않습니다." -ForegroundColor Yellow
    }
    if ($configChanged -and (Get-Process -Name "Hermes" -ErrorAction SilentlyContinue)) {
        Write-Host "[start-agent] 주의: Hermes가 이미 실행 중입니다. 모델 설정은 앱을 완전히 종료했다가 다시 실행해야 반영됩니다." -ForegroundColor Yellow
    }
    Write-Host "[start-agent] Hermes 데스크톱 앱을 실행합니다..." -ForegroundColor Cyan
    # VS Code 같은 Electron 앱 안에서 실행하면 그 환경(ELECTRON_RUN_AS_NODE 등)을 상속해 Hermes.exe 가 곧바로 종료 코드 0 으로 끝난다.
    # explorer.exe 를 거치면 사용자가 더블클릭할 때와 같은 깨끗한 환경으로 뜬다.
    $explorer = Join-Path $env:SystemRoot "explorer.exe"
    Start-Process -FilePath $explorer -ArgumentList "`"$hermesExe`""
    $waited = 0
    while (-not (Get-Process -Name "Hermes" -ErrorAction SilentlyContinue) -and $waited -lt 30) {
        Start-Sleep -Seconds 2
        $waited += 2
    }
    if (Get-Process -Name "Hermes" -ErrorAction SilentlyContinue) {
        Write-Host "[start-agent] Hermes 앱이 실행되었습니다 ($waited 초)." -ForegroundColor Green
    } else {
        Write-Host "[start-agent] 경고: Hermes 프로세스가 보이지 않습니다. 로그: $env:LOCALAPPDATA\hermes\logs" -ForegroundColor Yellow
    }
}

Write-Host "[start-agent] 완료 (config: $($cfg._name))." -ForegroundColor Green
