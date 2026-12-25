CREATE OR ALTER PROCEDURE dbo.GetClientReport
    @DateFrom date,
    @DateTo date
AS
BEGIN
    SET NOCOUNT ON;

    IF @DateFrom IS NULL OR @DateTo IS NULL
        THROW 50001, N'Параметри @DateFrom і @DateTo є обов''язковими.', 1;

    IF @DateFrom > @DateTo
        THROW 50002, N'@DateFrom не може бути пізніше за @DateTo.', 1;

    WITH SuccessfulTransactions AS (
        SELECT
            a.ClientId,
            t.AccountId,
            t.TransactionId,
            t.Amount
        FROM dbo.Transactions AS t
        JOIN dbo.Accounts AS a ON a.AccountId = t.AccountId
        WHERE a.IsActive = 1
            AND t.Status = 'SUCCESS'
            AND t.CreatedAt >= @DateFrom
            AND t.CreatedAt < DATEADD(day, 1, @DateTo)
    )
    SELECT
        c.ClientId,
        c.FullName,
        a.Currency,
        COUNT(DISTINCT a.AccountId) AS ActiveAccounts,
        COUNT(st.TransactionId) AS TransactionCount,
        COALESCE(SUM(st.Amount), 0) AS TotalAmount
    FROM dbo.Clients AS c
    JOIN dbo.Accounts AS a ON a.ClientId = c.ClientId AND a.IsActive = 1
    LEFT JOIN SuccessfulTransactions AS st ON st.AccountId = a.AccountId
    WHERE c.ClientId IN (
        SELECT ClientId
        FROM SuccessfulTransactions
        GROUP BY ClientId
        HAVING COUNT(*) > 10
    )
    GROUP BY c.ClientId, c.FullName, a.Currency
    ORDER BY c.ClientId, a.Currency;
END;
GO
