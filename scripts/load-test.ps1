[CmdletBinding()]
param(
    [string]$BaseUrl = "http://127.0.0.1:18080",
    [ValidateRange(1, 64)][int]$Workers = 12,
    [ValidateRange(10, 3600)][int]$DurationSeconds = 90,
    [ValidateRange(1000, 2000000)][int]$Iterations = 350000
)

$ErrorActionPreference = "Stop"
$Deadline = (Get-Date).AddSeconds($DurationSeconds)
$Jobs = 1..$Workers | ForEach-Object {
    Start-Job -ScriptBlock {
        param($Url, $Until, $Work)
        $Success = 0
        $Failed = 0
        while ((Get-Date) -lt $Until) {
            try {
                Invoke-RestMethod -Uri "$Url/work?iterations=$Work" -TimeoutSec 30 | Out-Null
                $Success++
            } catch {
                $Failed++
            }
        }
        [pscustomobject]@{ Success = $Success; Failed = $Failed }
    } -ArgumentList $BaseUrl, $Deadline, $Iterations
}

Write-Host "Generating bounded CPU load for $DurationSeconds seconds with $Workers workers..." -ForegroundColor Cyan
$Results = $Jobs | Wait-Job | Receive-Job
$Jobs | Remove-Job -Force
$Success = ($Results | Measure-Object Success -Sum).Sum
$Failed = ($Results | Measure-Object Failed -Sum).Sum
Write-Host "Complete: $Success successful requests, $Failed failures." -ForegroundColor Green
Write-Host "Observe scaling with: kubectl get hpa,pods -n status-api -w" -ForegroundColor Cyan

