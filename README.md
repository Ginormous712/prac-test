# Тестове завдання: T-SQL та Python / FastAPI

[![CI](https://github.com/Ginormous712/prac-test/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/Ginormous712/prac-test/actions/workflows/ci.yml)

Практичне завдання на роботу з MS SQL Server, транзакціями та розробку захищеного API. Кожне завдання виконано в окремій гілці.

Технічне завдання: [docs/bank_test_uk_no_grades.docx](docs/bank_test_uk_no_grades.docx)

## Стек

- MS SQL Server 2022, T-SQL
- Docker Compose
- Python, FastAPI
- OAuth 2.0, JWT
- Argon2 (pwdlib)
- pytest

## Завдання

| Завдання | Опис | Гілка |
|---|---|---|
| `task1` | T-SQL: звіт за клієнтами з понад 10 успішними операціями за період | [feat/task1](../../tree/feat/task1/task1) |
| `task2` | T-SQL: переказ коштів між рахунками в одній транзакції, із захистом від deadlock і повторного виконання | [feat/task2](../../tree/feat/task2/task2) |
| `task3` | FastAPI: два незалежні API, OAuth 2.0 / JWT, права користувачів у MS SQL Server | [feat/task3](../../tree/feat/task3/task3) |

Опис рішення, запуск і перевірка — у `README.md` відповідного завдання.

## Структура

| Шлях | Призначення |
|---|---|
| [`task1/`](task1/README.md) | Завдання 1: звіт за клієнтами |
| [`task2/`](task2/README.md) | Завдання 2: переказ між рахунками |
| [`task3/`](task3/README.md) | Завдання 3: захищений API |
| `docs/` | Технічне завдання |
| `docker-compose.yml` | Контейнер MS SQL Server 2022 |
| `.env.example` | Приклад конфігурації без секретів |

## Запуск MS SQL Server

Потрібен Docker.

1. Скопіювати `.env.example` у `.env` і задати `MSSQL_SA_PASSWORD`: від 8 символів, великі й малі літери та цифри.
2. Запустити контейнер:

```
docker compose up -d
```

3. Дочекатися статусу `healthy`:

```
docker compose ps
```

Сервер доступний на `localhost,1433`, користувач `sa`. Кожне завдання використовує окрему базу: `Task1`, `Task2`, `Task3`.

`docker compose down` видаляє контейнер разом із базами.
