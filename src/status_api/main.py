from __future__ import annotations

import hashlib
import os
import socket
import time
from datetime import UTC, datetime
from threading import Lock

from fastapi import FastAPI, Query, Response
from pydantic import BaseModel

STARTED_AT = time.monotonic()
REQUESTS = 0
REQUEST_LOCK = Lock()


class ServiceStatus(BaseModel):
    service: str
    status: str
    version: str
    environment: str
    hostname: str
    timestamp: datetime
    uptime_seconds: float


app = FastAPI(
    title="Kubernetes Status API Lab",
    version=os.getenv("APP_VERSION", "1.0.0"),
    description="A stateless API designed to demonstrate Kubernetes operations and autoscaling.",
)


@app.middleware("http")
async def count_requests(request, call_next):
    global REQUESTS
    with REQUEST_LOCK:
        REQUESTS += 1
    response = await call_next(request)
    response.headers["X-Pod-Name"] = socket.gethostname()
    return response


@app.get("/", response_model=ServiceStatus)
@app.get("/status", response_model=ServiceStatus)
def status() -> ServiceStatus:
    return ServiceStatus(
        service=os.getenv("SERVICE_NAME", "status-api"),
        status="operational",
        version=os.getenv("APP_VERSION", "1.0.0"),
        environment=os.getenv("APP_ENVIRONMENT", "development"),
        hostname=socket.gethostname(),
        timestamp=datetime.now(UTC),
        uptime_seconds=round(time.monotonic() - STARTED_AT, 3),
    )


@app.get("/healthz")
def health() -> dict[str, str]:
    return {"status": "healthy"}


@app.get("/readyz")
def readiness() -> dict[str, str]:
    return {"status": "ready"}


@app.get("/work")
def cpu_work(iterations: int = Query(default=120_000, ge=1_000, le=2_000_000)) -> dict[str, object]:
    """Perform bounded CPU work so the HPA can be demonstrated safely."""
    digest = b"kubernetes-status-api"
    started = time.monotonic()
    for _ in range(iterations):
        digest = hashlib.sha256(digest).digest()
    return {
        "status": "complete",
        "iterations": iterations,
        "duration_ms": round((time.monotonic() - started) * 1000, 2),
        "pod": socket.gethostname(),
        "checksum": digest.hex()[:16],
    }


@app.get("/metrics", response_class=Response)
def metrics() -> Response:
    with REQUEST_LOCK:
        request_count = REQUESTS
    uptime = time.monotonic() - STARTED_AT
    body = "\n".join(
        [
            "# HELP status_api_requests_total HTTP requests received by this pod.",
            "# TYPE status_api_requests_total counter",
            f"status_api_requests_total {request_count}",
            "# HELP status_api_uptime_seconds Process uptime in seconds.",
            "# TYPE status_api_uptime_seconds gauge",
            f"status_api_uptime_seconds {uptime:.3f}",
            "",
        ]
    )
    return Response(content=body, media_type="text/plain; version=0.0.4")
