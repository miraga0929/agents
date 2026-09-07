<#
.SYNOPSIS
    백그라운드로 실행 중인 llama-server 프로세스를 종료한다.

.DESCRIPTION
    start-agent.ps1로 띄운 llama-server는 hermes 대화형 세션을 종료해도 계속 살아있다.
    이 스크립트로 llama-server 프로세스를 찾아 종료한다.
#>

[CmdletBinding()]
param(
    [string]$HostAddr = "127.0.0.1",
    [int]$Port = 8080
)

$procs = Get-Process -Name "llama-server" -ErrorAction SilentlyContinue
if (-not $procs) {
    Write-Host "[stop-agent] 실행 중인 llama-server 프로세스가 없습니다." -ForegroundColor Yellow
    exit 0
}

foreach ($p in $procs) {
    Write-Host "[stop-agent] llama-server (PID $($p.Id)) 종료 중..." -ForegroundColor Cyan
    Stop-Process -Id $p.Id -Force
}

Write-Host "[stop-agent] 완료." -ForegroundColor Green
