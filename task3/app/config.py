from pathlib import Path

from pydantic import Field, SecretStr
from pydantic_settings import BaseSettings, SettingsConfigDict


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=Path(__file__).parent.parent / ".env")

    jwt_secret: SecretStr = Field(min_length=32)
    access_token_expire_minutes: int = Field(default=30, gt=0)
    db_host: str = "localhost"
    db_port: int = 1433
    db_name: str = "Task3"
    db_user: str
    db_password: SecretStr = Field(min_length=1)


settings = Settings()
