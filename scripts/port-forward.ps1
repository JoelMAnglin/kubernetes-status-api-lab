[CmdletBinding()]
param(
    [int]$LocalPort = 18080
)

$ErrorActionPreference = "Stop"
Write-Host "Status API: http://127.0.0.1:$LocalPort/status" -ForegroundColor Cyan
Write-Host "Swagger:    http://127.0.0.1:$LocalPort/docs" -ForegroundColor Cyan
kubectl port-forward --namespace status-api service/status-api "${LocalPort}:80"

