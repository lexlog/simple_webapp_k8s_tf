import pytest

from app import app


@pytest.fixture()
def client():
    app.config.update(TESTING=True)
    with app.test_client() as test_client:
        yield test_client


def test_home(client):
    response = client.get("/")
    assert response.status_code == 200
    body = response.get_json()
    assert body["status"] == "healthy"
    assert "version" in body


def test_health(client):
    response = client.get("/health")
    assert response.status_code == 200
    assert response.get_json() == {"status": "healthy"}


def test_health_check_alias(client):
    response = client.get("/health-check")
    assert response.status_code == 200
    assert response.get_json() == {"status": "healthy"}


def test_ready(client):
    response = client.get("/ready")
    assert response.status_code == 200
    assert response.get_json() == {"status": "ready"}


def test_config_does_not_expose_secret_values(client, monkeypatch):
    monkeypatch.setenv("SECRET_KEY", "super-secret")
    monkeypatch.setenv("DB_PASSWORD", "db-secret")

    response = client.get("/config")
    assert response.status_code == 200

    body = response.get_json()
    assert body["secrets_status"] == {"SECRET_KEY": "Yes", "DB_PASSWORD": "Yes"}
    assert "super-secret" not in response.get_data(as_text=True)
    assert "db-secret" not in response.get_data(as_text=True)
