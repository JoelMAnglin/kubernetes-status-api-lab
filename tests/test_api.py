from fastapi.testclient import TestClient

from status_api.main import app

client = TestClient(app)


def test_status_is_operational() -> None:
    response = client.get("/status")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "operational"
    assert body["service"] == "status-api"
    assert response.headers["X-Pod-Name"]


def test_health_and_readiness() -> None:
    assert client.get("/healthz").json() == {"status": "healthy"}
    assert client.get("/readyz").json() == {"status": "ready"}


def test_metrics_are_prometheus_compatible() -> None:
    response = client.get("/metrics")
    assert response.status_code == 200
    assert "status_api_requests_total" in response.text
    assert "status_api_uptime_seconds" in response.text


def test_work_endpoint_is_bounded() -> None:
    response = client.get("/work?iterations=1000")
    assert response.status_code == 200
    assert response.json()["iterations"] == 1000


def test_work_endpoint_rejects_unsafe_value() -> None:
    assert client.get("/work?iterations=2000001").status_code == 422
