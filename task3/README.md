# Завдання 3. Захищений API

Сервіс на FastAPI з OAuth 2.0 (Password flow) і JWT. Надає доступ до двох незалежних API залежно від прав користувача. Користувачі та права зберігаються в MS SQL Server.

## Структура

| Шлях | Призначення |
|---|---|
| `app/` | Код сервісу: `main.py`, `config.py`, `db.py`, `auth.py`, `schemas.py`, `routes/` |
| `schema.sql` | Таблиці, тестові користувачі, обліковий запис застосунку в БД |
| `tests/` | Автотести |
| `requirements.txt` | Залежності |
| `.env.example` | Приклад конфігурації без секретів |

## Ендпоїнти

| Метод і шлях | Доступ |
|---|---|
| `POST /token` | Публічний, видає access token |
| `GET /api1/accounts`, `GET /api1/accounts/{account_id}` | Право `api1` |
| `GET /api2/transfers`, `GET /api2/transfers/{transfer_id}` | Право `api2` |

Дані обох API демонстраційні, задані в коді.

## Логіка

- Паролі зберігаються як хеші Argon2.
- У токені є лише логін і термін дії. Права читаються з БД під час кожного запиту, тому їх відкликання або блокування користувача діє одразу.
- Суперкористувач (`IsSuperuser = 1`) має доступ до обох API без окремих прав.
- Обліковий запис застосунку в БД має лише право `SELECT`.
- У журнал пишуться результати входу, відхилені токени та відмови в доступі. Паролі й токени не журналюються.

| Статус | Причина |
|---|---|
| 401 | Невірний логін або пароль; токен відсутній, недійсний чи прострочений; користувач неактивний |
| 403 | Недостатньо прав |
| 404 | Запис не знайдено |
| 422 | Некоректні вхідні дані |
| 503 | База даних недоступна |

## Тестові облікові дані

| Логін | Пароль | Доступ |
|---|---|---|
| `user_a` | `usera123` | API №1 |
| `user_b` | `userb123` | Суперкористувач, обидва API |
| `user_c` | `UserC-demo-2026` | Неактивний, токен не видається |

Лише для локальної перевірки.

## Запуск

Потрібні Python 3.11+ і Docker.

### 1. Конфігурація

1. Скопіювати `.env.example` у `.env` у корені репозиторію і задати `MSSQL_SA_PASSWORD`.
2. Скопіювати `task3/.env.example` у `task3/.env` і задати:
   - `JWT_SECRET` — щонайменше 32 символи, наприклад `py -c "import secrets; print(secrets.token_urlsafe(48))"`;
   - `DB_PASSWORD` — новий пароль для `task3_app`: від 8 символів, великі й малі літери та цифри, без лапок.

### 2. База даних

З кореня репозиторію:

```
docker compose up -d --wait
docker cp task3/schema.sql mssql-test:/tmp
docker exec -it --env-file task3/.env mssql-test bash
```

Далі в оболонці контейнера:

```
export SQLCMDPASSWORD=$MSSQL_SA_PASSWORD
alias sqlcmd='/opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -C'
sqlcmd -Q "CREATE DATABASE Task3"
sqlcmd -d Task3 -b -i /tmp/schema.sql
```

`schema.sql` бере `DB_USER` і `DB_PASSWORD` зі змінних середовища, переданих через `--env-file`.

`docker compose down` видаляє контейнер разом із базою.

### 3. Сервер

З папки `task3` (PowerShell, без активації venv):

```powershell
py -m venv venv
.\venv\Scripts\python.exe -m pip install -r requirements.txt
.\venv\Scripts\uvicorn.exe app.main:app --reload
```

У Linux і macOS: `python3` замість `py`, `venv/bin/` замість `.\venv\Scripts\`, без `.exe`.

## Перевірка

### Swagger UI

1. Відкрити http://127.0.0.1:8000/docs.
2. Натиснути Authorize, ввести `username` і `password` з таблиці вище, решту полів залишити порожніми.
3. Виконати запит через Try it out. Для `user_a` запити до API №2 повертають 403.
4. Щоб змінити користувача: Authorize, Logout і увійти знову.

### PowerShell

```powershell
$base = "http://127.0.0.1:8000"

function Get-Token($username, $password) {
    (Invoke-RestMethod "$base/token" -Method Post -Body @{ username = $username; password = $password }).access_token
}

function Get-Status($path, $token) {
    $headers = @{}
    if ($token) { $headers.Authorization = "Bearer $token" }
    try { (Invoke-WebRequest "$base$path" -Headers $headers -UseBasicParsing).StatusCode }
    catch { [int]$_.Exception.Response.StatusCode }
}

$a = Get-Token "user_a" "usera123"
$b = Get-Token "user_b" "userb123"

Get-Status "/api1/accounts" $a       # 200
Get-Status "/api2/transfers" $a      # 403
Get-Status "/api1/accounts" $b       # 200
Get-Status "/api2/transfers" $b      # 200
Get-Status "/api1/accounts"          # 401
Get-Status "/api1/accounts" "bad"    # 401
Get-Status "/api1/accounts/999" $a   # 404
Get-Status "/api1/accounts/abc" $a   # 422

Invoke-RestMethod "$base/api1/accounts" -Headers @{ Authorization = "Bearer $a" }
```

### curl (bash)

```bash
curl -d "username=user_a" -d "password=usera123" http://127.0.0.1:8000/token
```

```json
{"access_token":"<JWT>","token_type":"bearer","expires_in":1800}
```

```bash
curl -H "Authorization: Bearer <JWT>" http://127.0.0.1:8000/api1/accounts
```

| Користувач | Запит | Статус | Відповідь |
|---|---|---|---|
| `user_a`, `user_b` | `GET /api1/accounts` | 200 | `[{"account_id":1,"currency":"UAH","balance":"1000.00"},{"account_id":2,"currency":"USD","balance":"300.00"}]` |
| `user_a` | `GET /api2/transfers` | 403 | `{"detail":"Недостатньо прав"}` |
| `user_b` | `GET /api2/transfers` | 200 | `[{"transfer_id":1,"from_account_id":1,"to_account_id":2,"amount":"100.00","created_at":"2026-01-15T10:30:00Z"}]` |
| Без токена | `GET /api1/accounts` | 401 | `{"detail":"Not authenticated"}` |
| Пошкоджений токен | `GET /api1/accounts` | 401 | `{"detail":"Недійсний або прострочений токен"}` |

### Тести

Тести працюють зі справжньою базою `Task3`, тому контейнер має бути запущений, а схема накочена. З папки `task3`:

```powershell
.\venv\Scripts\pytest.exe -v
```

## Демонстрація роботи

### Swagger UI: `user_a`, `GET /api1/accounts` — 200 OK

![Swagger UI: user_a, GET /api1/accounts, 200 OK](screenshots/swagger_api1_200.png)

### Swagger UI: `user_a`, `GET /api2/transfers` — 403 Forbidden

![Swagger UI: user_a, GET /api2/transfers, 403 Forbidden](screenshots/swagger_api2_403.png)

### Тести: 48 passed

![pytest -v: 48 passed](screenshots/pytest_results.png)
