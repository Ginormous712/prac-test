import jwt
import pytest

from app.config import settings
from tests.conftest import PASSWORDS


def test_valid_credentials_return_token(client):
    response = client.post("/token", data={"username": "user_a", "password": PASSWORDS["user_a"]})

    assert response.status_code == 200
    assert response.headers["cache-control"] == "no-store"
    body = response.json()
    assert body["token_type"] == "bearer"
    assert body["expires_in"] == settings.access_token_expire_minutes * 60
    payload = jwt.decode(body["access_token"], settings.jwt_secret.get_secret_value(), algorithms=["HS256"])
    assert payload["sub"] == "user_a"


@pytest.mark.parametrize(
    ("username", "password"),
    [
        ("user_a", "wrong"),
        ("unknown", "wrong"),
        ("user_c", PASSWORDS["user_c"]),
        ("' OR 1=1 --", "wrong"),
    ],
    ids=["wrong-password", "unknown-user", "inactive-user", "sql-injection"],
)
def test_invalid_credentials_return_401(client, username, password):
    response = client.post("/token", data={"username": username, "password": password})

    assert response.status_code == 401
    assert response.headers["www-authenticate"] == "Bearer"
    assert response.json() == {"detail": "Невірний логін або пароль"}


@pytest.mark.parametrize("data", [{}, {"username": "user_a"}, {"password": "x"}])
def test_incomplete_form_returns_422(client, data):
    assert client.post("/token", data=data).status_code == 422
