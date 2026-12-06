# 현재 8080 에 떠 있는 모델에 T1~T4 를 같은 설정으로 보내고 결과와 통계를 저장한다.
# 사용: .\run-compare.ps1 -Label qwen4
param([Parameter(Mandatory)][string]$Label)

$ask = "D:\dev\project_agents\agents\scripts\ask-local.ps1"
$root = "D:\dev\project_agents\agents\work\compare"
$out = Join-Path $root $Label
New-Item -ItemType Directory -Force $out | Out-Null
$statsFile = Join-Path $out "stats.txt"
"[$Label] $(Get-Date -Format s)  settings: thinking=on temperature=0.7 max_tokens=32768" | Set-Content $statsFile -Encoding utf8

$tests = @(
    @{ id = "t1"; ext = "json"; json = $true },
    @{ id = "t2"; ext = "json"; json = $true },
    @{ id = "t3"; ext = "md";   json = $false },
    @{ id = "t4"; ext = "json"; json = $true }
)
foreach ($t in $tests) {
    $args = @{
        PromptFile  = Join-Path $root "prompts\$($t.id).md"
        OutFile     = Join-Path $out "$($t.id).$($t.ext)"
        MaxTokens   = 32768
        Temperature = 0.7
        TimeoutSec  = 1800
    }
    if ($t.json) { $args.Json = $true }
    $line = & $ask @args 6>&1 | Out-String
    $code = $LASTEXITCODE
    "$($t.id) exit=$code $($line.Trim())" | Tee-Object -FilePath $statsFile -Append
}
