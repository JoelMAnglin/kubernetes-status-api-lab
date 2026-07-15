[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
kubectl delete namespace status-api --ignore-not-found=true
Write-Host "Kubernetes Status API Lab removed." -ForegroundColor Green

