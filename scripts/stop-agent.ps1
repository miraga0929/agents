<#
.SYNOPSIS
    start-agent.ps1 로 띄운 LLM 서버(llama-server / Strata)와 보조 서비스(TimesFM, ComfyUI 등)를 종료한다.

.DESCRIPTION
    -Config 없이 실행하면 모든 config 에 정의된 것을 전부 찾아 종료한다.
    -Config <이름> 을 주면 그 config 가 정의한 LLM 백엔드와 서비스만 종료한다.
    Hermes 데스크톱 앱은 종료하지 않는다 (직접 닫는다).

.EXAMPLE
    .\stop-agent.ps1                       # 전부 종료
    .\stop-agent.ps1 -Config qwen-flash    # Strata 만 종료
    .\stop-agent.ps1 -Config qwen27b       # llama-server 만 종료
#>

[CmdletBinding()]
param(
    [string]$Config
)

. (Join-Path $PSScriptRoot "agent-common.ps1")

if ($Config) {
    $cfg = Get-AgentConfig $Config
    $backend = Get-Prop $cfg.llm "backend"
    $services = @(Get-Prop $cfg "services" @())
    $strataDirs = @(if ($backend -eq "strata") { Expand-AgentPath $cfg.llm.data_dir })
    $stopLlama = ($backend -eq "llama")
} else {
    $services = @(Get-KnownServices)
    $strataDirs = @(Get-KnownStrataDirs)
    $stopLlama = $true
}

$any = $false
if ($stopLlama) {
    if (Stop-LlamaServer) { $any = $true } else { Write-Host "[stop-agent] 실행 중인 llama-server 프로세스가 없습니다." -ForegroundColor Yellow }
}
foreach ($d in $strataDirs) {
    if (Stop-StrataServer $d) { $any = $true } else { Write-Host "[stop-agent] 실행 중인 Strata 프로세스가 없습니다." -ForegroundColor Yellow }
}
foreach ($s in $services) {
    if (Stop-AgentService $s) { $any = $true } else { Write-Host "[stop-agent] 실행 중인 '$($s.name)' 서비스가 없습니다." -ForegroundColor Yellow }
}

Write-Host "[stop-agent] 완료." -ForegroundColor Green
