import pytest
from fastapi.testclient import TestClient

from app.main import app

PASSWORDS = {
    "user_a": "usera123",
    "user_b": "userb123",
    "user_c": "UserC-demo-2026",
}


@pytest.fixture(scope="session")
def client():
    with TestClient(app) as test_client:
        yield test_client


@pytest.fixture(scope="session")
def auth(client):
    def headers(username):
        response = client.post("/token", data={"username": username, "password": PASSWORDS[username]})
        assert response.status_code == 200
        return {"Authorization": f"Bearer {response.json()['access_token']}"}

    return {username: headers(username) for username in ("user_a", "user_b")}
