from dataclasses import dataclass

import pymssql

from app.config import settings


@dataclass(frozen=True)
class User:
    user_id: int
    username: str
    password_hash: str
    is_active: bool
    is_superuser: bool
    permissions: frozenset[str]

    def can_access(self, permission: str) -> bool:
        return self.is_superuser or permission in self.permissions


def get_user(username: str) -> User | None:
    with pymssql.connect(
        server=settings.db_host,
        port=str(settings.db_port),
        user=settings.db_user,
        password=settings.db_password.get_secret_value(),
        database=settings.db_name,
        login_timeout=5,
        timeout=10,
        encryption="require",
    ) as connection, connection.cursor() as cursor:
        cursor.execute(
            """
            SELECT u.UserId, u.Username, u.PasswordHash, u.IsActive, u.IsSuperuser, p.Permission
            FROM dbo.Users AS u
            LEFT JOIN dbo.UserPermissions AS p ON p.UserId = u.UserId
            WHERE u.Username = %s
            """,
            (username,),
        )
        rows = cursor.fetchall()

    if not rows:
        return None
    return User(*rows[0][:5], permissions=frozenset(row[5] for row in rows if row[5]))
