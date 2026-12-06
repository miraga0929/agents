# start-agent.ps1 / stop-agent.ps1 이 dot-source 하는 공통 함수 모음.
# 실행 구성은 agents\configs\*.json 에 정의한다 (LLM 백엔드, 보조 서비스, Hermes 실행 여부).
# llama.cpp / Strata / 이미지 모델은 GPU 를 나눠 쓸 수 없으므로, 새 config 를 시작하면 그 config 에 없는 것은 먼저 종료한다.

$script:ConfigDir = Join-Path (Split-Path $PSScriptRoot -Parent) "configs"

# ---------------------------------------------------------------- config

function Expand-AgentPath($Value) {
    if ($null -eq $Value) { return $null }
    return [Environment]::ExpandEnvironmentVariables([string]$Value)
}

function Get-Prop($Obj, [string]$Name, $Default = $null) {
    if ($Obj -and $Obj.PSObject.Properties[$Name] -and $null -ne $Obj.$Name) { return $Obj.$Name }
    return $Default
}

function Get-ConfigNames {
    if (-not (Test-Path $script:ConfigDir)) { return @() }
    return @(Get-ChildItem $script:ConfigDir -Filter *.json | Sort-Object Name | ForEach-Object { $_.BaseName })
}

function Get-AgentConfig([string]$Config) {
    # 이름(qwen27b) 또는 경로(.json) 둘 다 받는다
    $path = if (Test-Path $Config -PathType Leaf) { (Resolve-Path $Config).Path } else { Join-Path $script:ConfigDir "$Config.json" }
    if (-not (Test-Path $path)) {
        throw "config 를 찾을 수 없습니다: $Config`n사용 가능: $((Get-ConfigNames) -join ', ')"
    }
    try {
        $cfg = Get-Content $path -Raw -Encoding UTF8 | ConvertFrom-Json
    } catch {
        throw "config JSON 을 읽을 수 없습니다: $path`n$($_.Exception.Message)"
    }

    $backend = Get-Prop $cfg.llm "backend"
    if ($backend -and $backend -notin "llama", "strata") {
        throw "$path : llm.backend 는 llama 또는 strata 여야 합니다 (현재: $backend)"
    }
    if ($backend -eq "llama") {
        foreach ($k in "server_exe", "model_path", "port") {
            if ($null -eq (Get-Prop $cfg.llm $k)) { throw "$path : llm.$k 가 필요합니다 (backend=llama)" }
        }
    }
    if ($backend -eq "strata") {
        foreach ($k in "data_dir", "model", "model_dir", "port") {
            if ($null -eq (Get-Prop $cfg.llm $k)) { throw "$path : llm.$k 가 필요합니다 (backend=strata)" }
        }
    }
    foreach ($s in @(Get-Prop $cfg "services" @())) {
        foreach ($k in "name", "port") {
            if ($null -eq (Get-Prop $s $k)) { throw "$path : services[].$k 가 필요합니다" }
        }
        # kind "uvicorn": python + module 로 FastAPI 서비스 실행 (TimesFM 등)
        # kind "process": exe + args 로 임의 프로그램 실행 (ComfyUI 등). match 는 종료 때 프로세스를 찾는 커맨드라인 조각
        $kind = Get-Prop $s "kind" "uvicorn"
        if ($kind -notin "uvicorn", "process") { throw "$path : services[$($s.name)].kind 는 uvicorn 또는 process 여야 합니다" }
        $need = if ($kind -eq "uvicorn") { @("python", "module") } else { @("exe", "match") }
        foreach ($k in $need) {
            if ($null -eq (Get-Prop $s $k)) { throw "$path : services[$($s.name)].$k 가 필요합니다 (kind=$kind)" }
        }
    }

    $cfg | Add-Member -NotePropertyName _name -NotePropertyValue ([IO.Path]::GetFileNameWithoutExtension($path)) -Force
    $cfg | Add-Member -NotePropertyName _path -NotePropertyValue $path -Force
    return $cfg
}

# 모든 config 에 정의된 서비스(중복 module 제거) - "이 config 에 없는 서비스는 종료"할 때 대상 목록
function Get-KnownServices {
    $seen = @{}
    foreach ($n in Get-ConfigNames) {
        $c = Get-AgentConfig $n
        foreach ($s in @(Get-Prop $c "services" @())) {
            if (-not $seen.ContainsKey($s.name)) { $seen[$s.name] = $s }
        }
    }
    return @($seen.Values)
}

function Get-KnownStrataDirs {
    $dirs = @{}
    foreach ($n in Get-ConfigNames) {
        $c = Get-AgentConfig $n
        if ((Get-Prop $c.llm "backend") -eq "strata") { $dirs[(Expand-AgentPath $c.llm.data_dir)] = $true }
    }
    return @($dirs.Keys)
}

# ---------------------------------------------------------------- health

function Test-Healthy([string]$Url, [string]$Mode = "status") {
    # Mode "status": JSON 응답의 status 가 ok 인지 (llama-server /health, TimesFM /health)
    # Mode "http"  : HTTP 200 이면 정상 (Strata /v1/models)
    try {
        $resp = Invoke-RestMethod -Uri $Url -TimeoutSec 3 -ErrorAction Stop
        if ($Mode -eq "http") { return $true }
        return ($resp.status -eq "ok")
    } catch {
        return $false
    }
}

# ---------------------------------------------------------------- stop

function Stop-LlamaServer {
    $procs = Get-Process -Name "llama-server" -ErrorAction SilentlyContinue
    if (-not $procs) { return $false }
    foreach ($p in $procs) {
        Write-Host "[agent] llama-server (PID $($p.Id)) 종료 중..." -ForegroundColor Cyan
        Stop-Process -Id $p.Id -Force
    }
    return $true
}

function Stop-StrataServer([string]$DataDir) {
    $stopped = $false
    $exe = Join-Path $DataDir "terminal\current\bin\strata.cmd"

    # 1) Strata 자체 stop 명령 (자기가 띄운 서버만 정상 종료)
    if (Test-Path $exe) {
        $prevData = $env:STRATA_DATA_DIR
        $prevPath = $env:Path
        $env:STRATA_DATA_DIR = $DataDir
        $env:Path = "$env:Path;$env:SystemRoot\System32"
        try {
            $out = & $exe launch --stop 2>&1 | Out-String
            if ($out -notmatch "Nothing from") {
                Write-Host "[agent] Strata 서버 종료 요청: $($out.Trim())" -ForegroundColor Cyan
                $stopped = $true
            }
        } catch {
        } finally {
            $env:STRATA_DATA_DIR = $prevData
            $env:Path = $prevPath
        }
    }

    # 2) 남아있는 Strata 설치 폴더 소속 프로세스 정리 (엔진 / python)
    $prefix = $DataDir.TrimEnd('\') + "\"
    $left = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) }
    foreach ($p in $left) {
        Write-Host "[agent] Strata 프로세스 $($p.Name) (PID $($p.ProcessId)) 종료 중..." -ForegroundColor Cyan
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
        $stopped = $true
    }
    return $stopped
}

function Stop-AgentService($Svc) {
    $kind = Get-Prop $Svc "kind" "uvicorn"
    $pattern = if ($kind -eq "uvicorn") { "*uvicorn*$($Svc.module)*" } else { "*$($Svc.match)*" }
    $procs = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.CommandLine -like $pattern -and $_.ProcessId -ne $PID }
    if (-not $procs) { return $false }
    foreach ($p in $procs) {
        Write-Host "[agent] $($Svc.name) 서비스 (PID $($p.ProcessId)) 종료 중..." -ForegroundColor Cyan
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
    return $true
}

# ---------------------------------------------------------------- hermes

# Hermes config.yaml 의 model: 블록에서 키 값을 읽는다 (없으면 $null)
function Get-HermesModelSetting([string]$HermesConfig, [string]$Key) {
    if (-not (Test-Path $HermesConfig)) { return $null }
    $inModel = $false
    foreach ($line in Get-Content $HermesConfig) {
        if ($line -match '^model:\s*$') { $inModel = $true; continue }
        if ($inModel) {
            if ($line -match '^\S') { break }
            if ($line -match "^\s+${Key}:\s*(.+?)\s*$") { return $Matches[1] }
        }
    }
    return $null
}

function Set-HermesModel([string]$HermesConfig, [string]$BaseUrl, [string]$ModelName) {
    $hermes = (Get-Command hermes -ErrorAction SilentlyContinue).Source
    if (-not $hermes) { $hermes = Join-Path $env:LOCALAPPDATA "hermes\bin\hermes.exe" }
    if (-not (Test-Path $hermes)) { throw "hermes 실행 파일을 찾을 수 없습니다: $hermes" }

    $changed = $false
    if ((Get-HermesModelSetting $HermesConfig "base_url") -ne $BaseUrl) {
        & $hermes config set model.base_url $BaseUrl | Out-Null
        $changed = $true
    }
    if ((Get-HermesModelSetting $HermesConfig "default") -ne $ModelName) {
        & $hermes config set model.default $ModelName | Out-Null
        $changed = $true
    }
    if ($changed) {
        Write-Host "[agent] Hermes 모델 설정을 변경했습니다: $ModelName @ $BaseUrl" -ForegroundColor Cyan
    } else {
        Write-Host "[agent] Hermes 모델 설정이 이미 일치합니다: $ModelName @ $BaseUrl" -ForegroundColor Cyan
    }
    return $changed
}
