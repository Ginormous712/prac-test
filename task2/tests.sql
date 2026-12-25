SET QUOTED_IDENTIFIER ON;
GO

SET NOCOUNT, XACT_ABORT ON;

DECLARE @Results TABLE (Test nvarchar(100), Passed bit);
DECLARE @Key uniqueidentifier = NEWID();
DECLARE @From int = (SELECT ISNULL(MAX(AccountId), 0) + 1 FROM dbo.Accounts);
DECLARE @To int = @From + 1;

CREATE TABLE #Calls (
    CallId int IDENTITY,
    TransferId bigint,
    FromBalance decimal(18, 2),
    ToBalance decimal(18, 2),
    IsReplay bit
);

INSERT INTO dbo.Accounts (AccountId, Currency, Balance, IsActive)
VALUES (@From, 'UAH', 1000.00, 1), (@To, 'UAH', 500.00, 1);

INSERT INTO #Calls (TransferId, FromBalance, ToBalance, IsReplay)
EXEC dbo.TransferFunds @From, @To, 100.00, @Key;

INSERT INTO #Calls (TransferId, FromBalance, ToBalance, IsReplay)
EXEC dbo.TransferFunds @From, @To, 100.00, @Key;

INSERT INTO @Results
SELECT N'Успішний переказ: IsReplay = 0, залишки 900.00 і 600.00',
    IIF(EXISTS (SELECT * FROM #Calls WHERE CallId = 1 AND IsReplay = 0 AND FromBalance = 900.00 AND ToBalance = 600.00), 1, 0)
UNION ALL
SELECT N'Повтор із тим самим ключем: IsReplay = 1, той самий TransferId',
    IIF(EXISTS (
        SELECT *
        FROM #Calls AS c1
        JOIN #Calls AS c2 ON c2.TransferId = c1.TransferId
        WHERE c1.CallId = 1 AND c2.CallId = 2 AND c2.IsReplay = 1
    ), 1, 0);

BEGIN TRY
    EXEC dbo.TransferFunds @From, @To, 5000.00;
    INSERT INTO @Results VALUES (N'THROW 50007: недостатньо коштів', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50007: недостатньо коштів', IIF(ERROR_NUMBER() = 50007, 1, 0));
END CATCH;

BEGIN TRY
    EXEC dbo.TransferFunds @From, @To, 0;
    INSERT INTO @Results VALUES (N'THROW 50003: нульова сума', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50003: нульова сума', IIF(ERROR_NUMBER() = 50003, 1, 0));
END CATCH;

BEGIN TRY
    EXEC dbo.TransferFunds @From, @To, -100.00;
    INSERT INTO @Results VALUES (N'THROW 50003: від''ємна сума', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50003: від''ємна сума', IIF(ERROR_NUMBER() = 50003, 1, 0));
END CATCH;

BEGIN TRY
    EXEC dbo.TransferFunds @From, @From, 100.00;
    INSERT INTO @Results VALUES (N'THROW 50002: переказ самому собі', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50002: переказ самому собі', IIF(ERROR_NUMBER() = 50002, 1, 0));
END CATCH;

INSERT INTO @Results
SELECT N'Кошти переміщено один раз, у журналі один запис',
    IIF((SELECT Balance FROM dbo.Accounts WHERE AccountId = @From) = 900.00
        AND (SELECT Balance FROM dbo.Accounts WHERE AccountId = @To) = 600.00
        AND (SELECT COUNT(*) FROM dbo.Transfers WHERE FromAccountId IN (@From, @To)) = 1, 1, 0);

DELETE FROM dbo.Transfers
WHERE FromAccountId IN (@From, @To) OR ToAccountId IN (@From, @To);
DELETE FROM dbo.Accounts WHERE AccountId IN (@From, @To);
DROP TABLE #Calls;

SELECT Test, IIF(Passed = 1, 'PASS', 'FAIL') AS Result
FROM @Results;

IF EXISTS (SELECT * FROM @Results WHERE Passed = 0)
    THROW 50100, N'Є непройдені перевірки.', 1;
GO
