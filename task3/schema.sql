CREATE TABLE dbo.Users (
    UserId int IDENTITY NOT NULL PRIMARY KEY,
    Username nvarchar(50) NOT NULL UNIQUE,
    PasswordHash varchar(255) NOT NULL,
    IsActive bit NOT NULL DEFAULT 1,
    IsSuperuser bit NOT NULL DEFAULT 0
);

CREATE TABLE dbo.UserPermissions (
    UserId int NOT NULL REFERENCES dbo.Users (UserId),
    Permission varchar(20) NOT NULL CHECK (Permission IN ('api1', 'api2')),
    PRIMARY KEY (UserId, Permission)
);
GO

INSERT INTO dbo.Users (Username, PasswordHash, IsActive, IsSuperuser)
VALUES
    (N'user_a', '$argon2id$v=19$m=65536,t=3,p=4$YGUm51d+2SgHyU3iOzXaVQ$5mEfEZt4IH4/iFt/fP9RW6UjrSZwI2d7KuaQ45in/us', 1, 0),
    (N'user_b', '$argon2id$v=19$m=65536,t=3,p=4$Uh5A2Giu0a5cto+Qqm0n1g$uZXIpnHlrs93FPcJdYaAk4aJLbhzOaJI4xOp8jIcvFM', 1, 1),
    (N'user_c', '$argon2id$v=19$m=65536,t=3,p=4$K88mpiGpYgFrDYAhdTqjqA$8U+KwU9Nd01YEXsqeJfzIvSOfADk6AxskJhlZkIcu+M', 0, 0);

INSERT INTO dbo.UserPermissions (UserId, Permission)
SELECT UserId, 'api1'
FROM dbo.Users
WHERE Username IN (N'user_a', N'user_c');
GO

IF SUSER_ID('$(DB_USER)') IS NULL
    CREATE LOGIN [$(DB_USER)] WITH PASSWORD = '$(DB_PASSWORD)';

CREATE USER [$(DB_USER)] FOR LOGIN [$(DB_USER)];
GRANT SELECT ON SCHEMA::dbo TO [$(DB_USER)];
GO
