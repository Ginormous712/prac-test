SET NOCOUNT ON;

DECLARE @Results TABLE (Test nvarchar(100), Passed bit);

CREATE TABLE #Report (
    ClientId int,
    FullName nvarchar(200),
    Currency char(3),
    ActiveAccounts int,
    TransactionCount int,
    TotalAmount decimal(38, 2)
);

INSERT INTO #Report
EXEC dbo.GetClientReport '2026-01-01', '2026-01-31';

INSERT INTO @Results
SELECT N'Межі періоду: перша й остання мить входять, сусідні дні - ні',
    IIF(EXISTS (SELECT * FROM #Report WHERE ClientId = 1 AND TransactionCount = 12 AND TotalAmount = 12500.00), 1, 0)
UNION ALL
SELECT N'Поріг: рівно 10 операцій не входить',
    IIF(NOT EXISTS (SELECT * FROM #Report WHERE ClientId = 2), 1, 0)
UNION ALL
SELECT N'Поріг: 11 операцій у різних валютах входить',
    IIF((SELECT SUM(TransactionCount) FROM #Report WHERE ClientId = 3) = 11, 1, 0)
UNION ALL
SELECT N'Неактивний рахунок не враховується в порозі',
    IIF(NOT EXISTS (SELECT * FROM #Report WHERE ClientId = 4), 1, 0)
UNION ALL
SELECT N'ActiveAccounts не дублюється через JOIN',
    IIF((SELECT SUM(ActiveAccounts) FROM #Report WHERE ClientId IN (1, 7)) = 4, 1, 0);

TRUNCATE TABLE #Report;

INSERT INTO #Report
EXEC dbo.GetClientReport '2025-12-31', '2026-02-01';

INSERT INTO @Results
SELECT N'Межі періоду: розширений період додає сусідні дні',
    IIF(EXISTS (SELECT * FROM #Report WHERE ClientId = 1 AND TransactionCount = 14 AND TotalAmount = 15000.00), 1, 0);

BEGIN TRY
    EXEC dbo.GetClientReport NULL, '2026-01-31';
    INSERT INTO @Results VALUES (N'THROW 50001: @DateFrom = NULL', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50001: @DateFrom = NULL', IIF(ERROR_NUMBER() = 50001, 1, 0));
END CATCH;

BEGIN TRY
    EXEC dbo.GetClientReport '2026-01-01', NULL;
    INSERT INTO @Results VALUES (N'THROW 50001: @DateTo = NULL', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50001: @DateTo = NULL', IIF(ERROR_NUMBER() = 50001, 1, 0));
END CATCH;

BEGIN TRY
    EXEC dbo.GetClientReport '2026-02-01', '2026-01-31';
    INSERT INTO @Results VALUES (N'THROW 50002: @DateFrom > @DateTo', 0);
END TRY
BEGIN CATCH
    INSERT INTO @Results VALUES (N'THROW 50002: @DateFrom > @DateTo', IIF(ERROR_NUMBER() = 50002, 1, 0));
END CATCH;

DROP TABLE #Report;

SELECT Test, IIF(Passed = 1, 'PASS', 'FAIL') AS Result
FROM @Results;

IF EXISTS (SELECT * FROM @Results WHERE Passed = 0)
    THROW 50100, N'Є непройдені перевірки.', 1;
GO
