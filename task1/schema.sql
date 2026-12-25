CREATE TABLE dbo.Clients (
    ClientId int NOT NULL PRIMARY KEY,
    FullName nvarchar(200) NOT NULL
);

CREATE TABLE dbo.Accounts (
    AccountId int NOT NULL PRIMARY KEY,
    ClientId int NOT NULL REFERENCES dbo.Clients (ClientId),
    Currency char(3) NOT NULL,
    IsActive bit NOT NULL
);

CREATE TABLE dbo.Transactions (
    TransactionId bigint IDENTITY NOT NULL PRIMARY KEY,
    AccountId int NOT NULL REFERENCES dbo.Accounts (AccountId),
    Amount decimal(18, 2) NOT NULL,
    Status varchar(20) NOT NULL,
    CreatedAt datetime2 NOT NULL
);
GO

INSERT INTO dbo.Clients (ClientId, FullName)
VALUES
    (1, N'Клієнт 1'),
    (2, N'Клієнт 2'),
    (3, N'Клієнт 3'),
    (4, N'Клієнт 4'),
    (5, N'Клієнт 5'),
    (6, N'Клієнт 6'),
    (7, N'Клієнт 1'),
    (8, N'Клієнт 8'),
    (9, N'Клієнт 9'),
    (10, N'Клієнт 10'),
    (11, N'Клієнт 11'),
    (12, N'Клієнт 12'),
    (13, N'Клієнт 13'),
    (14, N'Клієнт 14'),
    (15, N'Клієнт 15');

INSERT INTO dbo.Accounts (AccountId, ClientId, Currency, IsActive)
VALUES
    (11, 1, 'UAH', 1),
    (12, 1, 'UAH', 1),
    (13, 1, 'UAH', 0),
    (21, 2, 'UAH', 1),
    (31, 3, 'UAH', 1),
    (32, 3, 'USD', 1),
    (33, 3, 'EUR', 1),
    (41, 4, 'UAH', 1),
    (42, 4, 'UAH', 0),
    (51, 5, 'UAH', 1),
    (71, 7, 'UAH', 1),
    (72, 7, 'UAH', 1),
    (81, 8, 'UAH', 1),
    (82, 8, 'USD', 1),
    (91, 9, 'UAH', 1),
    (101, 10, 'UAH', 1),
    (111, 11, 'EUR', 1),
    (112, 11, 'EUR', 0),
    (121, 12, 'UAH', 1),
    (131, 13, 'UAH', 1),
    (132, 13, 'UAH', 1),
    (133, 13, 'USD', 1),
    (141, 14, 'UAH', 0),
    (151, 15, 'USD', 1),
    (152, 15, 'EUR', 1),
    (153, 15, 'UAH', 0);

INSERT INTO dbo.Transactions (AccountId, Amount, Status, CreatedAt)
SELECT v.AccountId, v.Amount, v.Status, DATEADD(DAY, s.value, CAST(v.StartDate AS datetime2))
FROM (VALUES
    (11, 1000.00, 'SUCCESS', '2026-01-05', 5),
    (11, 1000.00, 'FAILED', '2026-01-05', 3),
    (12, 1000.00, 'SUCCESS', '2026-01-05', 5),
    (12, 1000.00, 'PENDING', '2026-01-05', 2),
    (13, 1000.00, 'SUCCESS', '2026-01-05', 4),
    (21, 100.00, 'SUCCESS', '2026-01-05', 10),
    (21, 100.00, 'FAILED', '2026-01-05', 5),
    (31, 200.00, 'SUCCESS', '2026-01-05', 6),
    (32, 10.50, 'SUCCESS', '2026-01-05', 5),
    (41, 300.00, 'SUCCESS', '2026-01-05', 8),
    (42, 300.00, 'SUCCESS', '2026-01-05', 5),
    (71, 50.00, 'SUCCESS', '2026-01-05', 11),
    (81, 750.00, 'SUCCESS', '2026-01-02', 15),
    (81, 750.00, 'FAILED', '2026-01-10', 2),
    (82, 45.25, 'SUCCESS', '2026-01-08', 12),
    (91, 320.40, 'SUCCESS', '2026-01-03', 20),
    (91, 320.40, 'SUCCESS', '2026-02-02', 14),
    (101, 1500.00, 'SUCCESS', '2026-01-10', 9),
    (101, 1500.00, 'PENDING', '2026-01-10', 4),
    (111, 80.00, 'SUCCESS', '2026-01-12', 11),
    (112, 80.00, 'SUCCESS', '2026-01-12', 3),
    (121, 640.00, 'SUCCESS', '2025-12-01', 13),
    (121, 640.00, 'SUCCESS', '2026-01-15', 4),
    (131, 210.00, 'SUCCESS', '2026-01-06', 7),
    (132, 99.99, 'SUCCESS', '2026-01-14', 7),
    (133, 25.00, 'SUCCESS', '2026-01-20', 3),
    (141, 400.00, 'SUCCESS', '2026-01-05', 15),
    (151, 12.75, 'SUCCESS', '2026-01-01', 25),
    (152, 60.00, 'SUCCESS', '2026-01-18', 2)
) AS v (AccountId, Amount, Status, StartDate, TransactionCount)
CROSS APPLY GENERATE_SERIES(1, v.TransactionCount) AS s;

INSERT INTO dbo.Transactions (AccountId, Amount, Status, CreatedAt)
VALUES
    (11, 1250.00, 'SUCCESS', '2026-01-01T00:00:00'),
    (12, 1250.00, 'SUCCESS', '2026-01-31T23:59:59.9999999'),
    (11, 1250.00, 'SUCCESS', '2025-12-31T23:59:59.9999999'),
    (12, 1250.00, 'SUCCESS', '2026-02-01T00:00:00');
GO
