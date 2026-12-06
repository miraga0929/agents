<#
.SYNOPSIS
  로컬 llama-server(OpenAI 호환 /v1/chat/completions)에 요청 하나를 보내고 답을 돌려준다.
  Claude Code 서브에이전트(qwen4-local)가 로컬 모델에 일을 맡길 때 쓴다.

.EXAMPLE
  .\ask-local.ps1 -PromptFile task.md -OutFile result.json -Json
  .\ask-local.ps1 -Prompt "한 줄로 자기소개" -NoThink

  종료 코드: 0 성공, 2 서버가 안 떠 있음, 3 요청 실패, 4 -Json 인데 결과가 JSON 이 아님
#>
param(
    [string]$Prompt,
    [string]$PromptFile,
    [string]$System,
    [string]$SystemFile,
    [string]$OutFile,
    [int]$MaxTokens = 8192,
    [double]$Temperature = 0.7,
    [switch]$NoThink,      # 생각(thinking) 끄기: chat_template_kwargs.enable_thinking=false
    [switch]$Json,         # 결과가 유효한 JSON 인지 검사 (코드펜스는 벗겨서 저장)
    [string]$BaseUrl = "http://127.0.0.1:8080",
    [int]$TimeoutSec = 900
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

# 이 PC 밖으로는 보내지 않는다
$u = [Uri]$BaseUrl
if ($u.Host -notin @("127.0.0.1", "localhost", "::1")) {
    Write-Error "[ask-local] BaseUrl 은 이 PC(127.0.0.1/localhost)만 허용합니다: $BaseUrl"
    exit 3
}

if ($PromptFile) { $Prompt = Get-Content -LiteralPath $PromptFile -Raw -Encoding utf8 }
if ($SystemFile) { $System = Get-Content -LiteralPath $SystemFile -Raw -Encoding utf8 }
if ([string]::IsNullOrWhiteSpace($Prompt)) { Write-Error "[ask-local] -Prompt 또는 -PromptFile 이 필요합니다."; exit 3 }

try {
    $h = Invoke-RestMethod -Uri "$BaseUrl/health" -TimeoutSec 5
} catch {
    Write-Host "[ask-local] llama-server 가 $BaseUrl 에서 응답하지 않습니다. 먼저 실행하세요:" -ForegroundColor Yellow
    Write-Host "  D:\dev\project_agents\agents\scripts\start-agent.ps1 -Config qwen4-35b"
    exit 2
}

$messages = @()
if ($System) { $messages += @{ role = "system"; content = $System } }
$messages += @{ role = "user"; content = $Prompt }

$body = @{
    messages    = $messages
    max_tokens  = $MaxTokens
    temperature = $Temperature
    stream      = $false
}
if ($NoThink) { $body.chat_template_kwargs = @{ enable_thinking = $false } }

$bytes = [System.Text.Encoding]::UTF8.GetBytes(($body | ConvertTo-Json -Depth 8))
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    $r = Invoke-RestMethod -Uri "$BaseUrl/v1/chat/completions" -Method Post -ContentType "application/json; charset=utf-8" -Body $bytes -TimeoutSec $TimeoutSec
} catch {
    Write-Error "[ask-local] 요청 실패: $($_.Exception.Message)"
    exit 3
}
$sw.Stop()

$msg = $r.choices[0].message
$content = [string]$msg.content
$finish = $r.choices[0].finish_reason

$jsonOk = $null
if ($Json) {
    $t = $content.Trim()
    if ($t -match '(?s)^```[a-zA-Z]*\s*(.*?)\s*```$') { $t = $Matches[1] }
    try { $null = $t | ConvertFrom-Json -Depth 64; $jsonOk = $true; $content = $t } catch { $jsonOk = $false }
}

if ($OutFile) {
    $dir = Split-Path $OutFile -Parent
    if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
    [IO.File]::WriteAllText($OutFile, $content, [Text.UTF8Encoding]::new($false))
} else {
    Write-Output $content
}

$tm = $r.timings
$thinkChars = if ($msg.reasoning_content) { ([string]$msg.reasoning_content).Length } else { 0 }
$stats = "[ask-local] finish=$finish  total=$([math]::Round($sw.Elapsed.TotalSeconds,1))s"
if ($tm) { $stats += "  prompt_tokens=$($tm.prompt_n)  gen_tokens=$($tm.predicted_n)  gen_speed=$([math]::Round($tm.predicted_per_second,1))tok/s" }
$stats += "  thinking_chars=$thinkChars"
if ($OutFile) { $stats += "  saved=$OutFile ($($content.Length) chars)" }
if ($Json) { $stats += "  json_valid=$jsonOk" }
Write-Host $stats

if ($Json -and -not $jsonOk) { exit 4 }
exit 0
