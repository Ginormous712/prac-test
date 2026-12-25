from datetime import UTC, datetime, timedelta

import jwt
import pymssql
import pytest

from app import auth as auth_module
from app import db
from app.config import settings
from tests.conftest import PASSWORDS

API1 = "/api1/accounts"
API2 = "/api2/transfers"
SECRET = settings.jwt_secret.get_secret_value()


def make_token(secret=SECRET, algorithm="HS256", **claims):
    payload = {"sub": "user_b", "exp": datetime.now(UTC) + timedelta(minutes=5)} | claims
    return jwt.encode({k: v for k, v in payload.items() if v is not None}, secret, algorithm=algorithm)


@pytest.mark.parametrize(
    ("username", "url", "expected"),
    [
        ("user_a", API1, 200),
        ("user_a", f"{API1}/1", 200),
        ("user_a", API2, 403),
        ("user_a", f"{API2}/1", 403),
        ("user_b", API1, 200),
        ("user_b", f"{API1}/1", 200),
        ("user_b", API2, 200),
        ("user_b", f"{API2}/1", 200),
    ],
)
def test_access_matrix(client, auth, username, url, expected):
    assert client.get(url, headers=auth[username]).status_code == expected


@pytest.mark.parametrize("url", [API1, f"{API1}/1", API2, f"{API2}/1"])
def test_missing_token_returns_401(client, url):
    response = client.get(url)

    assert response.status_code == 401
    assert response.headers["www-authenticate"] == "Bearer"


@pytest.mark.parametrize(
    "token",
    [
        "not-a-jwt",
        make_token()[:-5] + "AAAAA",
        make_token(exp=datetime.now(UTC) - timedelta(seconds=1)),
        make_token(secret="x" * 32),
        make_token(secret=None, algorithm="none"),
        make_token(exp=None),
        make_token(sub=None),
        make_token(sub="unknown"),
        make_token(sub="user_c"),
    ],
    ids=[
        "malformed",
        "bad-signature",
        "expired",
        "foreign-secret",
        "alg-none",
        "no-exp",
        "no-sub",
        "unknown-user",
        "inactive-user",
    ],
)
@pytest.mark.parametrize("url", [API1, API2])
def test_invalid_token_returns_401(client, url, token):
    response = client.get(url, headers={"Authorization": f"Bearer {token}"})

    assert response.status_code == 401
    assert response.headers["www-authenticate"] == "Bearer"


def test_revoked_permission_applies_to_issued_token(client, auth, monkeypatch):
    revoked = db.User(1, "user_a", "", True, False, frozenset())
    monkeypatch.setattr(auth_module, "get_user", lambda username: revoked)

    assert client.get(API1, headers=auth["user_a"]).status_code == 403


@pytest.mark.parametrize(
    ("url", "expected"),
    [
        (f"{API1}/abc", 422),
        (f"{API1}/0", 422),
        (f"{API1}/999", 404),
        (f"{API2}/abc", 422),
        (f"{API2}/999", 404),
    ],
)
def test_invalid_input(client, auth, url, expected):
    assert client.get(url, headers=auth["user_b"]).status_code == expected


@pytest.mark.parametrize("path_id", ["999", "abc"])
def test_forbidden_user_cannot_probe_ids(client, auth, path_id):
    assert client.get(f"{API2}/{path_id}", headers=auth["user_a"]).status_code == 403


def test_database_failure_returns_503(client, auth, monkeypatch):
    def fail(**kwargs):
        raise pymssql.OperationalError("connection refused")

    monkeypatch.setattr(db.pymssql, "connect", fail)
    response = client.get(API1, headers=auth["user_a"])

    assert response.status_code == 503
    assert response.json() == {"detail": "Сервіс тимчасово недоступний"}


def test_logs_do_not_contain_secrets(client, caplog):
    caplog.set_level("DEBUG")
    credentials = {"username": "user_a", "password": PASSWORDS["user_a"]}
    token = client.post("/token", data=credentials).json()["access_token"]
    client.post("/token", data=credentials | {"password": "wrong-secret-value"})
    client.get(API2, headers={"Authorization": f"Bearer {token}"})
    client.get(API1, headers={"Authorization": f"Bearer {token}x"})

    assert "Login succeeded" in caplog.text
    assert "Login failed" in caplog.text
    assert "Access denied" in caplog.text
    assert "Token rejected" in caplog.text
    for secret in (PASSWORDS["user_a"], "wrong-secret-value", token, SECRET):
        assert secret not in caplog.text
