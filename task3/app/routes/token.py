from typing import Annotated

from fastapi import APIRouter, Depends, Response
from fastapi.security import OAuth2PasswordRequestForm

from app.auth import authenticate, create_access_token
from app.config import settings
from app.schemas import Token

router = APIRouter(tags=["OAuth 2.0"])


@router.post("/token")
def issue_token(form: Annotated[OAuth2PasswordRequestForm, Depends()], response: Response) -> Token:
    user = authenticate(form.username, form.password)
    response.headers["Cache-Control"] = "no-store"
    return Token(
        access_token=create_access_token(user.username),
        expires_in=settings.access_token_expire_minutes * 60,
    )
