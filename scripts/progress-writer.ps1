<#
.SYNOPSIS
    설치/다운로드 진행 상황과 서비스 상태를 3초마다 JSON 파일로 기록한다 (agent-progress mod 가 읽는다).

.DESCRIPTION
    기록 항목
      - tasks[] : ComfyUI conda 환경 설치, ComfyUI 모델 다운로드(Qwen-Image / Wan 2.2)
      - services[] : strata(:8090), comfyui(:8188), llama(:8080), timesfm(:8081) 응답 여부
      - system : GPU 메모리, RAM
    백그라운드로 계속 돈다. 끝내려면 이 프로세스를 종료한다 (Get-CimInstance Win32_Process | ? CommandLine -like '*progress-writer*').

.EXAMPLE
    .\progress-writer.ps1 -Once      # 한 번만 기록하고 종료 (확인용)
#>

[CmdletBinding()]
param(
    [string]$OutFile = "D:\dev\project_agents\agents\status\progress.json",
    [string]$LogDir = "C:\Users\paul7\AppData\Local\Temp\claude\d--dev-project-agents\c1393cc1-75c6-4040-9518-df138097b8aa\scratchpad",
    [string]$ComfyDir = "D:\dev\project_agents\comfyui",
    [int]$IntervalSec = 3,
    [switch]$Once
)

$ErrorActionPreference = "SilentlyContinue"
$ExpectedModelsGB = 97.8   # Qwen-Image Turbo int8 세트 17.3 + Wan 2.2 80.5 (Hugging Face 표기, 10^9 바이트)

# models\ 아래에 최종적으로 있어야 하는 파일
$ExpectedFiles = @(
    "diffusion_models\qwen_image_2.1_turbo_int8_convrot.safetensors",
    "text_encoders\qwen3vl_8b_int8_convrot.safetensors",
    "vae\qwen_image_2.1_vae_bf16.safetensors",
    "diffusion_models\wan2.2_ti2v_5B_fp16.safetensors",
    "diffusion_models\wan2.2_t2v_high_noise_14B_fp8_scaled.safetensors",
    "diffusion_models\wan2.2_t2v_low_noise_14B_fp8_scaled.safetensors",
    "diffusion_models\wan2.2_i2v_high_noise_14B_fp8_scaled.safetensors",
    "diffusion_models\wan2.2_i2v_low_noise_14B_fp8_scaled.safetensors",
    "loras\wan2.2_t2v_lightx2v_4steps_lora_v1.1_high_noise.safetensors",
    "loras\wan2.2_t2v_lightx2v_4steps_lora_v1.1_low_noise.safetensors",
    "loras\wan2.2_i2v_lightx2v_4steps_lora_v1_high_noise.safetensors",
    "loras\wan2.2_i2v_lightx2v_4steps_lora_v1_low_noise.safetensors",
    "text_encoders\umt5_xxl_fp8_e4m3fn_scaled.safetensors",
    "vae\wan_2.1_vae.safetensors",
    "vae\wan2.2_vae.safetensors"
)

function Test-Alive([string]$Pattern) {
    $p = Get-CimInstance Win32_Process | Where-Object { $_.CommandLine -match $Pattern -and $_.ProcessId -ne $PID }
    return [bool]$p
}

function Get-LastLine([string]$Path, [int]$Max = 90) {
    if (-not (Test-Path $Path)) { return "" }
    $line = (Get-Content $Path -Tail 20 | ForEach-Object { ($_ -replace '[\x00-\x1f]', ' ').Trim() } | Where-Object { $_ } | Select-Object -Last 1)
    if (-not $line) { return "" }
    if ($line.Length -gt $Max) { return $line.Substring(0, $Max - 1) + "…" }
    return $line
}

function Get-DirBytes([string[]]$Paths) {
    $sum = 0L
    foreach ($p in $Paths) {
        if (Test-Path $p) {
            $m = Get-ChildItem $p -Recurse -File -Force | Measure-Object Length -Sum
            if ($m.Sum) { $sum += [int64]$m.Sum }
        }
    }
    return $sum
}

function Test-Up([string]$Url) {
    try { return ((Invoke-WebRequest -Uri $Url -UseBasicParsing -TimeoutSec 1).StatusCode -eq 200) } catch { return $false }
}

function Get-Snapshot {
    $tasks = @()

    # 1) ComfyUI conda 환경
    $envLog = Join-Path $LogDir "comfy-env.log"
    $envAlive = Test-Alive 'install-comfy-env\.ps1'
    $envDone = (Test-Path $envLog) -and (Select-String -Path $envLog -Pattern '^torch .* cuda True' -Quiet)
    $envState = if ($envAlive) { "running" } elseif ($envDone) { "done" } elseif (Test-Path $envLog) { "failed" } else { "idle" }
    $envDetail = if ($envDone) { (Select-String -Path $envLog -Pattern '^torch .* cuda' | Select-Object -Last 1).Line } else { Get-LastLine $envLog }
    $tasks += [ordered]@{ id = "comfy-env"; label = "ComfyUI 환경"; state = $envState; percent = $null; detail = $envDetail }

    # 2) 모델 다운로드
    $modelsDir = Join-Path $ComfyDir "models"
    $bytes = Get-DirBytes @($modelsDir, (Join-Path $ComfyDir "_dl_wan"), (Join-Path $ComfyDir "_dl_wan_extra"))
    $gb = [math]::Round($bytes / 1e9, 1)
    $dlAlive = Test-Alive 'download-comfy-(models|missing)\.ps1'
    $missing = @($ExpectedFiles | Where-Object { -not (Test-Path (Join-Path $modelsDir $_)) })
    $dlState = if ($dlAlive) { "running" } elseif ($missing.Count -eq 0) { "done" } else { "failed" }
    $pct = [math]::Min(100, [math]::Round($bytes / 1e9 / $ExpectedModelsGB * 100))
    if ($dlState -eq "done") { $pct = 100 }
    $stage = Get-LastLine (Join-Path $LogDir "comfy-models.log") 40
    $dlDetail = "{0:N1} / {1:N1} GB" -f $gb, $ExpectedModelsGB
    if ($dlState -eq "failed") { $dlDetail += " (누락 $($missing.Count)개)" }
    elseif ($dlState -eq "running" -and $stage) { $dlDetail += "  $stage" }
    $tasks += [ordered]@{ id = "comfy-models"; label = "모델 다운로드"; state = $dlState; percent = $pct; detail = $dlDetail }

    # 서비스
    $services = @(
        [ordered]@{ name = "strata"; port = 8090; up = (Test-Up "http://127.0.0.1:8090/v1/models") },
        [ordered]@{ name = "comfyui"; port = 8188; up = (Test-Up "http://127.0.0.1:8188/system_stats") },
        [ordered]@{ name = "llama"; port = 8080; up = (Test-Up "http://127.0.0.1:8080/health") },
        [ordered]@{ name = "timesfm"; port = 8081; up = (Test-Up "http://127.0.0.1:8081/health") }
    )

    # 시스템
    $gpus = @()
    $nv = "$env:SystemRoot\System32\nvidia-smi.exe"
    if (Test-Path $nv) {
        foreach ($l in (& $nv --query-gpu=index,memory.used,memory.total --format=csv,noheader,nounits)) {
            $f = $l -split ',\s*'
            if ($f.Count -ge 3) { $gpus += [ordered]@{ index = [int]$f[0]; usedGB = [math]::Round([double]$f[1] / 1024, 1); totalGB = [math]::Round([double]$f[2] / 1024, 1) } }
        }
    }
    $os = Get-CimInstance Win32_OperatingSystem
    $ram = [ordered]@{
        usedGB  = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        totalGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    }

    return [ordered]@{
        updatedMs = [DateTimeOffset]::UtcNow.ToUnixTimeMilliseconds()
        tasks     = $tasks
        services  = $services
        system    = [ordered]@{ gpus = $gpus; ram = $ram }
    }
}

New-Item -ItemType Directory -Force (Split-Path $OutFile -Parent) | Out-Null
do {
    $json = (Get-Snapshot) | ConvertTo-Json -Depth 6
    $tmp = "$OutFile.tmp"
    Set-Content -Path $tmp -Value $json -Encoding UTF8
    Move-Item -Path $tmp -Destination $OutFile -Force
    if (-not $Once) { Start-Sleep -Seconds $IntervalSec }
} while (-not $Once)
