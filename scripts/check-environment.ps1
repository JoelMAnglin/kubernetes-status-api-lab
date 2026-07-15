[CmdletBinding()]
param()

$ErrorActionPreference = "Stop"
$RequiredCommands = @("docker", "kubectl", "git", "python")

foreach ($Command in $RequiredCommands) {
    if (-not (Get-Command $Command -ErrorAction SilentlyContinue)) {
        throw "Required command '$Command' was not found in PATH."
    }
    Write-Host "[OK] $Command" -ForegroundColor Green
}

docker info *> $null
if ($LASTEXITCODE -ne 0) { throw "Docker Desktop is installed but its engine is not ready." }
Write-Host "[OK] Docker engine is ready" -ForegroundColor Green

$Context = kubectl config current-context 2>$null
if ($LASTEXITCODE -ne 0 -or -not $Context) {
    throw "No Kubernetes context is active. Enable Kubernetes in Docker Desktop first."
}
Write-Host "[OK] Kubernetes context: $Context" -ForegroundColor Green

kubectl cluster-info *> $null
if ($LASTEXITCODE -ne 0) { throw "The Kubernetes API is not reachable." }
Write-Host "[OK] Kubernetes cluster is reachable" -ForegroundColor Green

$Metrics = kubectl get --raw "/apis/metrics.k8s.io/v1beta1/nodes" 2>$null
if ($LASTEXITCODE -eq 0 -and $Metrics) {
    Write-Host "[OK] Metrics API is available; HPA can calculate CPU utilization" -ForegroundColor Green
} else {
    Write-Warning "Metrics API is unavailable. The app will run, but HPA will show <unknown>."
}

