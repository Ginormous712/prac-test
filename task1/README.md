# Завдання 1. Звіт за клієнтами

Процедура `dbo.GetClientReport(@DateFrom date, @DateTo date)` повертає по одному рядку на клієнта та валюту: `ClientId`, `FullName`, `Currency`, `ActiveAccounts`, `TransactionCount`, `TotalAmount`.

- `schema.sql` — таблиці та тестові дані
- `report.sql` — процедура

## Логіка

- Враховуються лише активні рахунки та операції зі `Status = 'SUCCESS'`.
- Обидві дати періоду включно: `CreatedAt >= @DateFrom AND CreatedAt < @DateTo + 1 день`.
- `COUNT(DISTINCT a.AccountId)` не дає JOIN з операціями дублювати кількість рахунків.
- Клієнти відбираються окремим підзапитом із `HAVING COUNT(*) > 10`.
- Якщо параметр дорівнює `NULL` або `@DateFrom > @DateTo`, процедура повертає помилку (50001, 50002).

## Припущення

- Поріг «понад 10 операцій» застосовується до клієнта загалом, за всіма його валютами. Клієнт із 6 операціями в UAH та 5 в USD входить у звіт.
- Операції за неактивними рахунками не враховуються ні в сумах, ні в порозі.
- `ActiveAccounts` включає активні рахунки без операцій за період. Якщо у валюті є лише такі рахунки, рядок виводиться з нульовими кількістю та сумою.
- `IsActive` — поточний стан рахунку: історії змін у схемі з ТЗ немає.
- Усі колонки `NOT NULL`.
- `@DateTo = '9999-12-31'` не підтримується: додавання дня виходить за межі типу `date`.

## Запуск

Потрібен MS SQL Server 2022, порожня база з рівнем сумісності 160 (`schema.sql` використовує `GENERATE_SERIES`).

### Локальний sqlcmd

З папки `task1`:

```
sqlcmd -S localhost -E -Q "CREATE DATABASE Task1"
sqlcmd -S localhost -E -d Task1 -f 65001 -b -i schema.sql
sqlcmd -S localhost -E -d Task1 -f 65001 -b -i report.sql
sqlcmd -S localhost -E -d Task1 -Q "EXEC dbo.GetClientReport '2026-01-01', '2026-01-31'"
```

Для SQL-автентифікації замість `-E` вказати `-U <користувач>`; для самопідписаного сертифіката додати `-C`.

### Через Docker

З кореня репозиторію. Перед першим запуском скопіювати `.env.example` у `.env` і задати `MSSQL_SA_PASSWORD`.

```
docker compose up -d --wait
docker cp task1 mssql-test:/tmp
docker exec -it mssql-test bash
```

Далі в оболонці контейнера:

```
cd /tmp/task1
export SQLCMDPASSWORD=$MSSQL_SA_PASSWORD
alias sqlcmd='/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C'
sqlcmd -Q "CREATE DATABASE Task1"
sqlcmd -d Task1 -b -i schema.sql
sqlcmd -d Task1 -b -i report.sql
sqlcmd -d Task1 -W -Q "EXEC dbo.GetClientReport '2026-01-01', '2026-01-31'"
```

`docker compose down` видаляє контейнер разом із базою.

### Очікуваний результат

За січень 2026 на тестових даних:

| ClientId | FullName | Currency | ActiveAccounts | TransactionCount | TotalAmount |
|---|---|---|---|---|---|
| 1 | Клієнт 1 | UAH | 2 | 12 | 12500.00 |
| 3 | Клієнт 3 | EUR | 1 | 0 | 0.00 |
| 3 | Клієнт 3 | UAH | 1 | 6 | 1200.00 |
| 3 | Клієнт 3 | USD | 1 | 5 | 52.50 |
| 7 | Клієнт 1 | UAH | 2 | 11 | 550.00 |
| 8 | Клієнт 8 | UAH | 1 | 15 | 11250.00 |
| 8 | Клієнт 8 | USD | 1 | 12 | 543.00 |
| 9 | Клієнт 9 | UAH | 1 | 20 | 6408.00 |
| 11 | Клієнт 11 | EUR | 1 | 11 | 880.00 |
| 13 | Клієнт 13 | UAH | 2 | 14 | 2169.93 |
| 13 | Клієнт 13 | USD | 1 | 3 | 75.00 |
| 15 | Клієнт 15 | EUR | 1 | 2 | 120.00 |
| 15 | Клієнт 15 | USD | 1 | 25 | 318.75 |
