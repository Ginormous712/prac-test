SET QUOTED_IDENTIFIER ON;
GO

CREATE OR ALTER PROCEDURE dbo.TransferFunds
    @FromAccountId int,
    @ToAccountId int,
    @Amount decimal(18, 2),
    @IdempotencyKey uniqueidentifier = NULL
AS
BEGIN
    SET NOCOUNT, XACT_ABORT ON;

    IF @FromAccountId IS NULL OR @ToAccountId IS NULL OR @Amount IS NULL
        THROW 50001, N'Параметри @FromAccountId, @ToAccountId і @Amount є обов''язковими.', 1;

    IF @FromAccountId = @ToAccountId
        THROW 50002, N'Рахунки списання та зарахування мають бути різними.', 1;

    IF @Amount <= 0
        THROW 50003, N'Сума переказу має бути більшою за нуль.', 1;

    DECLARE
        @LockedId int,
        @FromCurrency char(3), @FromBalance decimal(18, 2), @FromIsActive bit,
        @ToCurrency char(3), @ToBalance decimal(18, 2), @ToIsActive bit,
        @TransferId bigint, @IsSameRequest bit, @IsReplay bit = 0;

    BEGIN TRY
        BEGIN TRAN;

        -- Два окремі запити: ORDER BY в одному SELECT не гарантує порядку взяття блокувань
        SELECT @LockedId = AccountId
        FROM dbo.Accounts WITH (ROWLOCK, UPDLOCK, HOLDLOCK)
        WHERE AccountId = LEAST(@FromAccountId, @ToAccountId);

        SELECT @LockedId = AccountId
        FROM dbo.Accounts WITH (ROWLOCK, UPDLOCK, HOLDLOCK)
        WHERE AccountId = GREATEST(@FromAccountId, @ToAccountId);

        SELECT @FromCurrency = Currency, @FromBalance = Balance, @FromIsActive = IsActive
        FROM dbo.Accounts
        WHERE AccountId = @FromAccountId;

        SELECT @ToCurrency = Currency, @ToBalance = Balance, @ToIsActive = IsActive
        FROM dbo.Accounts
        WHERE AccountId = @ToAccountId;

        SELECT
            @TransferId = TransferId,
            @IsReplay = 1,
            @IsSameRequest = IIF(FromAccountId = @FromAccountId AND ToAccountId = @ToAccountId AND Amount = @Amount, 1, 0)
        FROM dbo.Transfers
        WHERE IdempotencyKey = @IdempotencyKey;

        IF @IsSameRequest = 0
            THROW 50008, N'Ключ ідемпотентності вже використано для іншого переказу.', 1;

        IF @IsReplay = 0
        BEGIN
            IF @FromCurrency IS NULL OR @ToCurrency IS NULL
                THROW 50004, N'Рахунок списання або зарахування не існує.', 1;

            IF @FromIsActive = 0 OR @ToIsActive = 0
                THROW 50005, N'Рахунок списання або зарахування неактивний.', 1;

            IF @FromCurrency <> @ToCurrency
                THROW 50006, N'Валюти рахунків не збігаються.', 1;

            IF @FromBalance < @Amount
                THROW 50007, N'Недостатньо коштів на рахунку списання.', 1;

            UPDATE dbo.Accounts
            SET @FromBalance = Balance = Balance - @Amount
            WHERE AccountId = @FromAccountId;

            UPDATE dbo.Accounts
            SET @ToBalance = Balance = Balance + @Amount
            WHERE AccountId = @ToAccountId;

            INSERT INTO dbo.Transfers (FromAccountId, ToAccountId, Amount, IdempotencyKey)
            VALUES (@FromAccountId, @ToAccountId, @Amount, @IdempotencyKey);

            SET @TransferId = SCOPE_IDENTITY();
        END;

        COMMIT;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK;

        -- Той самий ключ паралельно використано для іншої пари рахунків
        IF ERROR_NUMBER() = 2601
            THROW 50008, N'Ключ ідемпотентності вже використано для іншого переказу.', 1;

        THROW;
    END CATCH;

    SELECT
        @TransferId AS TransferId,
        @FromBalance AS FromBalance,
        @ToBalance AS ToBalance,
        @IsReplay AS IsReplay;
END;
GO

PRINT N'Успішний переказ';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 2, @Amount = 100.00;
GO

PRINT N'Недостатньо коштів';
EXEC dbo.TransferFunds @FromAccountId = 5, @ToAccountId = 1, @Amount = 100.00;
GO

PRINT N'Різні валюти';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 3, @Amount = 100.00;
GO

PRINT N'Неактивний рахунок';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 4, @Amount = 100.00;
GO

PRINT N'Неіснуючий рахунок';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 99, @Amount = 100.00;
GO

PRINT N'Той самий рахунок';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 1, @Amount = 100.00;
GO

PRINT N'Від''ємна сума';
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 2, @Amount = -100.00;
GO

PRINT N'Повторний виклик з тим самим ключем, потім той самий ключ з іншою сумою';
DECLARE @Key uniqueidentifier = NEWID();
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 2, @Amount = 50.00, @IdempotencyKey = @Key;
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 2, @Amount = 50.00, @IdempotencyKey = @Key;
EXEC dbo.TransferFunds @FromAccountId = 1, @ToAccountId = 2, @Amount = 70.00, @IdempotencyKey = @Key;
GO

SELECT AccountId, Currency, Balance, IsActive FROM dbo.Accounts;
SELECT TransferId, FromAccountId, ToAccountId, Amount, IdempotencyKey FROM dbo.Transfers;
GO
