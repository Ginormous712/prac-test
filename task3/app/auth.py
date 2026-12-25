import logging
from collections.abc import Callable
from datetime import UTC, datetime, timedelta
from typing import Annotated

import jwt
from fastapi import Depends, HTTPException, status
from fastapi.security import OAuth2PasswordBearer
from pwdlib import PasswordHash

from app.config import settings
from app.db import User, get_user

ALGORITHM = "HS256"

logger = logging.getLogger(__name__)
password_hash = PasswordHash.recommended()
# Для неіснуючого користувача хеш теж перевіряється, щоб час відповіді не видавав наявність логіна
DUMMY_HASH = password_hash.hash("dummy")
oauth2_scheme = OAuth2PasswordBearer(tokenUrl="token")


def unauthorized(detail: str) -> HTTPException:
    return HTTPException(status.HTTP_401_UNAUTHORIZED, detail, {"WWW-Authenticate": "Bearer"})


def authenticate(username: str, password: str) -> User:
    user = get_user(username)
    is_valid = password_hash.verify(password, user.password_hash if user else DUMMY_HASH)
    if not user or not is_valid or not user.is_active:
        logger.warning("Login failed: user_id=%s", user.user_id if user else None)
        raise unauthorized("Невірний логін або пароль")
    logger.info("Login succeeded: user_id=%s", user.user_id)
    return user


def create_access_token(username: str) -> str:
    expires_at = datetime.now(UTC) + timedelta(minutes=settings.access_token_expire_minutes)
    return jwt.encode(
        {"sub": username, "exp": expires_at},
        settings.jwt_secret.get_secret_value(),
        algorithm=ALGORITHM,
    )


def get_current_user(token: Annotated[str, Depends(oauth2_scheme)]) -> User:
    try:
        payload = jwt.decode(
            token,
            settings.jwt_secret.get_secret_value(),
            algorithms=[ALGORITHM],
            options={"require": ["sub", "exp"]},
        )
    except jwt.InvalidTokenError as error:
        logger.warning("Token rejected: %s", type(error).__name__)
        raise unauthorized("Недійсний або прострочений токен") from error

    user = get_user(payload["sub"])
    if not user or not user.is_active:
        logger.warning("Token rejected: user is missing or inactive")
        raise unauthorized("Недійсний або прострочений токен")
    return user


def require_permission(permission: str) -> Callable[[User], None]:
    def check(user: Annotated[User, Depends(get_current_user)]) -> None:
        if not user.can_access(permission):
            logger.warning("Access denied: user_id=%s permission=%s", user.user_id, permission)
            raise HTTPException(status.HTTP_403_FORBIDDEN, "Недостатньо прав")

    return check
