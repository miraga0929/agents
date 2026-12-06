<#
.SYNOPSIS
  Gemini CLI 를 한 번 실행(헤드리스 -p 모드)해 답을 받는다.
  Claude Code 서브에이전트(gemini-research)가 자료 조사·분석, 아이디어 검토를 맡길 때 쓴다.

.NOTES
  - 인증: Google AI Studio API 키. C:\Users\paul7\.gemini\.env 에 GEMINI_API_KEY=... 를 사용자가 직접 넣는다.
    (구글 계정 로그인 방식은 2026-12 기준 "Gemini Code Assist for individuals" 지원 종료로 쓸 수 없음)
  - 항상 비어 있는 전용 작업 폴더에서 실행해 프로젝트 파일을 읽지 못하게 한다.
  - 승인 모드는 기본값(파일 쓰기·셸 실행 같은 도구는 자동 거부). --yolo 는 쓰지 않는다.
  - 프롬프트는 외부(구글)로 전송된다. 개인정보·비공개 코드는 넣지 않는다.

.EXAMPLE
  .\ask-gemini.ps1 -PromptFile task.md -OutFile result.md

  종료 코드: 0 성공, 2 인증 안 됨(API 키 없음), 3 실행 실패, 5 시간 초과
#>
param(
    [string]$Prompt,
    [string]$PromptFile,
    [string]$OutFile,
    [string]$Model,
    [string]$WorkDir = "D:\dev\project_agents\agents\work\gemini\run",
    [int]$TimeoutSec = 600
)

$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8

if (-not (Get-Command gemini -ErrorAction SilentlyContinue)) { Write-Error "[ask-gemini] gemini 명령이 없습니다 (npm install -g @google/gemini-cli)."; exit 3 }
if ($PromptFile) { $Prompt = Get-Content -LiteralPath $PromptFile -Raw -Encoding utf8 }
if ([string]::IsNullOrWhiteSpace($Prompt)) { Write-Error "[ask-gemini] -Prompt 또는 -PromptFile 이 필요합니다."; exit 3 }

New-Item -ItemType Directory -Force $WorkDir | Out-Null
$promptPath = Join-Path $WorkDir "_prompt.txt"
[IO.File]::WriteAllText($promptPath, $Prompt, [Text.UTF8Encoding]::new($false))

$sw = [Diagnostics.Stopwatch]::StartNew()
$job = Start-Job -ScriptBlock {
    param($dir, $promptPath, $model)
    Set-Location $dir
    $env:GEMINI_CLI_TRUST_WORKSPACE = "true"
    Remove-Item Env:GOOGLE_GENAI_USE_GCA -ErrorAction SilentlyContinue
    $cliArgs = @("-p", "Follow the instructions in the input above.", "--output-format", "json")
    if ($model) { $cliArgs += @("-m", $model) }
    Get-Content -LiteralPath $promptPath -Raw -Encoding utf8 | gemini @cliArgs 2>&1 | Out-String
} -ArgumentList $WorkDir, $promptPath, $Model

if (-not (Wait-Job $job -Timeout $TimeoutSec)) {
    Stop-Job $job; Remove-Job $job -Force
    Write-Host "[ask-gemini] 시간 초과 (${TimeoutSec}s)"
    exit 5
}
$raw = Receive-Job $job; Remove-Job $job -Force
$sw.Stop()

if ($raw -match 'Please set an Auth method|GEMINI_API_KEY|API key not valid|API_KEY_INVALID|no longer supported') {
    Write-Host "[ask-gemini] 인증 실패: C:\Users\paul7\.gemini\.env 에 GEMINI_API_KEY=<키> 를 넣었는지 확인하세요."
    Write-Host ($raw.Trim() -split "`n" | Select-Object -Last 3)
    exit 2
}

# --output-format json: { "response": "...", "stats": {...} } 형태를 기대. 파싱이 안 되면 원문을 그대로 쓴다.
$content = $raw
$statsText = ""
$jsonStart = $raw.IndexOf("{")
if ($jsonStart -ge 0) {
    try {
        $obj = $raw.Substring($jsonStart) | ConvertFrom-Json -Depth 64
        if ($obj.error) { Write-Host "[ask-gemini] 오류: $($obj.error.message)"; exit 3 }
        if ($null -ne $obj.response) {
            $content = [string]$obj.response
            $models = $obj.stats.models
            if ($models) {
                $statsText = ($models.PSObject.Properties | ForEach-Object { "$($_.Name) in=$($_.Value.tokens.prompt) out=$($_.Value.tokens.candidates)" }) -join "; "
            }
            $tools = $obj.stats.tools.byName
            if ($tools) { $statsText += "  tools=" + (($tools.PSObject.Properties | ForEach-Object { "$($_.Name)x$($_.Value.count)" }) -join ",") }
        }
    } catch { }
}

if ($OutFile) {
    $dir = Split-Path $OutFile -Parent
    if ($dir) { New-Item -ItemType Directory -Force $dir | Out-Null }
    [IO.File]::WriteAllText($OutFile, $content, [Text.UTF8Encoding]::new($false))
} else {
    Write-Output $content
}
$line = "[ask-gemini] total=$([math]::Round($sw.Elapsed.TotalSeconds,1))s"
if ($statsText) { $line += "  $statsText" }
if ($OutFile) { $line += "  saved=$OutFile ($($content.Length) chars)" }
Write-Host $line
exit 0
