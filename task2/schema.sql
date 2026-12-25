SET QUOTED_IDENTIFIER ON;
GO

CREATE TABLE dbo.Accounts (
    AccountId int NOT NULL PRIMARY KEY,
    Currency char(3) NOT NULL,
    Balance decimal(18, 2) NOT NULL CHECK (Balance >= 0),
    IsActive bit NOT NULL
);

CREATE TABLE dbo.Transfers (
    TransferId bigint IDENTITY NOT NULL PRIMARY KEY,
    FromAccountId int NOT NULL REFERENCES dbo.Accounts (AccountId),
    ToAccountId int NOT NULL REFERENCES dbo.Accounts (AccountId),
    Amount decimal(18, 2) NOT NULL CHECK (Amount > 0),
    CreatedAt datetime2 NOT NULL DEFAULT SYSUTCDATETIME(),
    IdempotencyKey uniqueidentifier NULL,
    CHECK (FromAccountId <> ToAccountId)
);

CREATE UNIQUE INDEX UX_Transfers_IdempotencyKey
    ON dbo.Transfers (IdempotencyKey)
    WHERE IdempotencyKey IS NOT NULL;
GO

INSERT INTO dbo.Accounts (AccountId, Currency, Balance, IsActive)
VALUES
    (1, 'UAH', 1000.00, 1),
    (2, 'UAH', 500.00, 1),
    (3, 'USD', 300.00, 1),
    (4, 'UAH', 200.00, 0),
    (5, 'UAH', 5.00, 1);
GO
