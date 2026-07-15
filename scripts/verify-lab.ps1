[CmdletBinding()]
param(
    [string]$BaseUrl = "http://127.0.0.1:18080"
)

$ErrorActionPreference = "Stop"
$Checks = @(
    @{ Name = "status"; Path = "/status"; Expected = "operational" },
    @{ Name = "liveness"; Path = "/healthz"; Expected = "healthy" },
    @{ Name = "readiness"; Path = "/readyz"; Expected = "ready" }
)

foreach ($Check in $Checks) {
    $Result = Invoke-RestMethod -Uri "$BaseUrl$($Check.Path)" -TimeoutSec 10
    if ($Result.status -ne $Check.Expected) {
        throw "$($Check.Name) check returned '$($Result.status)' instead of '$($Check.Expected)'."
    }
    Write-Host "[PASS] $($Check.Name): $($Result.status)" -ForegroundColor Green
}

$Metrics = Invoke-WebRequest -Uri "$BaseUrl/metrics" -TimeoutSec 10 -UseBasicParsing
if ($Metrics.Content -notmatch "status_api_requests_total") { throw "Metrics endpoint is invalid." }
Write-Host "[PASS] Prometheus metrics" -ForegroundColor Green

$Pods = kubectl get pods --namespace status-api --selector app.kubernetes.io/name=status-api --output json | ConvertFrom-Json
$ReadyPods = @($Pods.items | Where-Object { $_.status.containerStatuses[0].ready }).Count
if ($ReadyPods -lt 2) { throw "Expected at least two ready pods; found $ReadyPods." }
Write-Host "[PASS] $ReadyPods Kubernetes pods are ready" -ForegroundColor Green

