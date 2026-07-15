# Kubernetes Status API Lab

A repeatable Kubernetes portfolio project that packages a Python status API as a secure container,
runs two highly available replicas, and scales to six pods under measured CPU demand.

![Swagger API surface](docs/evidence/swagger-api.png)

## What this proves

- Containerization with a non-root, read-only runtime
- Kubernetes Deployments, Services, ConfigMaps, NetworkPolicies, and Kustomize overlays
- Liveness and readiness probes
- CPU requests/limits and Horizontal Pod Autoscaling from 2 to 6 replicas
- Rolling updates with zero configured unavailable pods
- Self-healing after pod deletion
- Prometheus-compatible metrics and optional ServiceMonitor integration
- Automated tests, linting, container build, Compose validation, and manifest validation in CI

## Architecture

```text
PowerShell load generator
          |
   port-forward / Ingress
          |
     Kubernetes Service
          |
   Status API Deployment  <---- Horizontal Pod Autoscaler
      2 to 6 pods                    |
          |                          |
       /metrics                Metrics API (CPU)
          |
   Prometheus + Grafana (optional)
```

The API is stateless by design. Kubernetes can replace and scale pods safely without replication or
shared-storage complexity. See [the detailed architecture](docs/architecture.md).

## Prerequisites

Reference environment:

- Windows 11
- Docker Desktop with Kubernetes enabled
- PowerShell 5.1 or PowerShell 7
- `docker`, `kubectl`, `git`, and Python 3.12 in `PATH`
- Kubernetes Metrics API for the HPA demonstration

In Docker Desktop, open **Settings > Kubernetes**, enable Kubernetes, select **Apply & restart**, and
wait until the cluster is running. Product screens can change; confirm the current Docker Desktop
documentation if the option has moved.

## Repeatable quick start

Open PowerShell in the repository root.

### 1. Validate the workstation

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\check-environment.ps1"
```

The script stops when Docker, Kubernetes, or required commands are unavailable. A missing Metrics
API produces a warning because normal deployment still works, but HPA CPU values remain unknown.

### 2. Deploy the lab

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\deploy-local.ps1"
```

This command builds `kubernetes-status-api-lab:local`, applies the local Kustomize overlay, waits for
the Deployment, and prints the pods, Service, and HPA.

### 3. Open a local connection

Keep this command running in a second PowerShell window:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\port-forward.ps1"
```

Open:

- Status: http://127.0.0.1:18080/status
- Swagger: http://127.0.0.1:18080/docs
- Metrics: http://127.0.0.1:18080/metrics

### 4. Verify the deployment

In the first window:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\verify-lab.ps1"
kubectl get deployment,pods,service,hpa -n status-api
```

Expected result: at least two ready pods and passing status, liveness, readiness, and metrics checks.

## Demonstrate autoscaling

Start a live view:

```powershell
kubectl get hpa,pods -n status-api -w
```

In another window, with port-forwarding still active:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\load-test.ps1" `
  -Workers 12 -DurationSeconds 90 -Iterations 350000
```

The HPA targets 50% average CPU utilization and can increase the Deployment from two to six pods.
Actual timing depends on workstation CPU, metrics collection, and cluster scheduling. Capture:

```powershell
kubectl get hpa -n status-api
kubectl get pods -n status-api -o wide
kubectl describe hpa status-api -n status-api
```

The repository proves the HPA configuration through version-controlled manifests and CI. Record an
observed 2-to-6 scaling result only after running this section against a cluster with a working
Metrics API.

After load stops, the 60-second scale-down stabilization window prevents immediate replica churn.

## Demonstrate self-healing

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\failure-recovery.ps1"
```

The script deletes one API pod and waits while the Deployment restores the desired replica count.

## Demonstrate a rolling update

```powershell
kubectl set env deployment/status-api -n status-api APP_VERSION=1.0.1
kubectl rollout status deployment/status-api -n status-api --timeout=120s
kubectl rollout history deployment/status-api -n status-api
```

The Deployment uses `maxUnavailable: 0` and `maxSurge: 1`. Undo the demonstration with:

```powershell
kubectl rollout undo deployment/status-api -n status-api
```

## Optional observability stack

The pods expose `/metrics` and Prometheus scrape annotations. If a Prometheus Operator is already
installed, apply:

```powershell
kubectl apply -f .\k8s\optional\service-monitor.yaml
```

Suggested Grafana panels:

- `rate(status_api_requests_total[1m])` — requests per second
- `status_api_uptime_seconds` — per-pod uptime
- `sum(kube_deployment_status_replicas{namespace="status-api"})` — replicas
- CPU and memory per pod from your cluster metrics source

The optional manifest is kept separate because `ServiceMonitor` requires the Prometheus Operator
custom resource definition.

## Optional Ingress

After installing an NGINX Ingress controller:

```powershell
kubectl apply -f .\k8s\optional\ingress.yaml
```

Map `status-api.local` to the Ingress address in the Windows hosts file only if your local cluster
requires it. Port-forwarding remains the most repeatable default because it needs no controller.

## Local development and CI checks

```powershell
python -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install -e ".[dev]"
python -m pytest
python -m ruff check .
python -m ruff format --check .
docker compose config --quiet
kubectl kustomize .\k8s\overlays\local
```

GitHub Actions repeats these checks, builds the image, and validates Kubernetes resources.

## Cleanup

Stop port-forwarding with `Ctrl+C`, then run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\scripts\cleanup.ps1"
```

## Troubleshooting

See the [troubleshooting runbook](docs/troubleshooting.md) for missing metrics, `ImagePullBackOff`,
port conflicts, readiness failures, logs, events, and HPA diagnosis.

## AWS/EKS evolution

The local version maps cleanly to AWS:

1. Push the image to Amazon ECR.
2. Deploy the same base resources to Amazon EKS through an environment overlay.
3. Replace local access with AWS Load Balancer Controller.
4. Use IAM Roles for Service Accounts where AWS API access is required.
5. Integrate AWS Secrets Manager through External Secrets rather than committing credentials.
6. Send metrics to Amazon Managed Service for Prometheus and visualize them in Amazon Managed Grafana.

## Security model

- No credentials are required or committed.
- The container runs as UID/GID 10001 with all Linux capabilities dropped.
- Privilege escalation and service-account token mounting are disabled.
- The root filesystem is read-only.
- CPU and memory limits reduce noisy-neighbor risk.
- The `/work` endpoint is deliberately bounded and is intended only for this isolated lab.

## Recruiter-ready result

> Built a containerized Python API on Kubernetes with two highly available replicas, health probes,
> resource controls, Prometheus metrics, self-healing, zero-unavailable rolling updates, and CPU-based
> autoscaling to six pods; automated validation through GitHub Actions and repeatable PowerShell
> runbooks.
