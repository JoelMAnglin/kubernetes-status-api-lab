[CmdletBinding()]
param(
    [switch]$SkipBuild
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Push-Location $RepoRoot
try {
    & "$PSScriptRoot\check-environment.ps1"
    if (-not $SkipBuild) {
        docker build --tag kubernetes-status-api-lab:local .
        if ($LASTEXITCODE -ne 0) { throw "Container build failed." }
    }

    kubectl apply --server-side --filename k8s/base/namespace.yaml
    kubectl apply --kustomize k8s/overlays/local
    if ($LASTEXITCODE -ne 0) { throw "Kubernetes deployment failed." }

    kubectl rollout status deployment/status-api --namespace status-api --timeout=120s
    if ($LASTEXITCODE -ne 0) { throw "Deployment did not become ready." }

    kubectl get pods,service,hpa --namespace status-api
    Write-Host "Deployment complete. Run .\scripts\port-forward.ps1 in a separate PowerShell window." -ForegroundColor Cyan
} finally {
    Pop-Location
}

