[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$Before = kubectl get pods -n status-api -l app.kubernetes.io/name=status-api -o json | ConvertFrom-Json
$Pod = $Before.items | Select-Object -First 1
if (-not $Pod) { throw "No status-api pod was found." }

Write-Host "Deleting pod $($Pod.metadata.name) to demonstrate self-healing..." -ForegroundColor Yellow
kubectl delete pod $Pod.metadata.name --namespace status-api
kubectl rollout status deployment/status-api --namespace status-api --timeout=120s
kubectl get pods --namespace status-api --selector app.kubernetes.io/name=status-api --output wide
Write-Host "Deployment restored the desired replica count." -ForegroundColor Green

