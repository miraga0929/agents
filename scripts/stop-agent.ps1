<#
.SYNOPSIS
    백그라운드로 실행 중인 llama-server / TimesFM 서버 프로세스를 종료한다.

.DESCRIPTION
    start-agent.ps1로 띄운 두 백엔드(llama-server, TimesFM uvicorn 서버)는
    Hermes 데스크톱 앱을 종료해도 계속 살아있다. 이 스크립트로 둘 다 찾아 종료한다.
#>

[CmdletBinding()]
param()

# llama-server
$llamaProcs = Get-Process -Name "llama-server" -ErrorAction SilentlyContinue
if ($llamaProcs) {
    foreach ($p in $llamaProcs) {
        Write-Host "[stop-agent] llama-server (PID $($p.Id)) 종료 중..." -ForegroundColor Cyan
        Stop-Process -Id $p.Id -Force
    }
} else {
    Write-Host "[stop-agent] 실행 중인 llama-server 프로세스가 없습니다." -ForegroundColor Yellow
}

# TimesFM 서버 (python -m uvicorn timesfm_server:app 형태로 실행되므로 커맨드라인으로 식별)
$timesfmProcs = Get-CimInstance Win32_Process -Filter "Name = 'python.exe'" -ErrorAction SilentlyContinue |
    Where-Object { $_.CommandLine -like "*timesfm_server:app*" }

if ($timesfmProcs) {
    foreach ($p in $timesfmProcs) {
        Write-Host "[stop-agent] TimesFM 서버 (PID $($p.ProcessId)) 종료 중..." -ForegroundColor Cyan
        Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue
    }
} else {
    Write-Host "[stop-agent] 실행 중인 TimesFM 서버 프로세스가 없습니다." -ForegroundColor Yellow
}

Write-Host "[stop-agent] 완료." -ForegroundColor Green
