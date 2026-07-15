# Evidence

## Verified locally

- [Swagger API surface](swagger-api.png) — the running container exposes status, health, readiness,
  bounded CPU work, and Prometheus metrics endpoints.
- Five automated tests pass.
- Ruff linting and formatting checks pass.
- The container builds and serves `/status` as UID/GID `10001:10001`.
- Docker Compose validates and the local Kustomize overlay renders successfully.
- All PowerShell scripts parse without syntax errors.

## Requires an enabled Kubernetes cluster

Docker Desktop Kubernetes was not enabled during the initial repository build. The HPA, pod
replacement, and rolling-update procedures are therefore documented as repeatable demonstrations,
not presented as observed results. Add timestamped screenshots here after executing the README on a
cluster with a working Metrics API.

