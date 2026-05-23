# Лабораторная работа №3
## Автоматизированная работа с хранилищами данных с использованием фреймворка dbt (data build tool)

**Предметная область: кофейня (Coffee)**

---

## Цель работы

Научиться автоматизировать работу с хранилищами данных с использованием фреймворка dbt (data build tool): развернуть приложение, разработать скрипты витрины данных и настроить их автоматический запуск.

---

## Стек технологий

- **Python 3.12** + виртуальное окружение (`venv`)
- **dbt-core 1.8.4** — фреймворк трансформации данных
- **dbt-duckdb 1.8.4** — адаптер для встраиваемой СУБД DuckDB
- **DuckDB** — аналитическая база данных (файл `dev.duckdb`)
- **Ubuntu 24.04** (среда выполнения — Killercoda)

---

## Структура проекта

```
coffee_mart/
├── dbt_project.yml              # Конфигурация проекта
├── seeds/                       # Исходные данные (CSV)
│   ├── raw_customers.csv
│   ├── raw_orders.csv
│   ├── raw_products.csv
│   ├── raw_stores.csv
│   └── schema.yml               # Типы колонок для seeds
└── models/
    ├── staging/                 # Слой стейджинга (views)
    │   ├── stg_customers.sql
    │   ├── stg_orders.sql
    │   ├── stg_products.sql
    │   └── stg_stores.sql
    └── marts/                   # Слой витрин (tables)
        ├── dim_customers.sql
        ├── dim_date.sql
        ├── dim_products.sql
        ├── dim_stores.sql
        ├── fct_orders.sql
        └── schema.yml           # Тесты качества данных
```

---

## Описание моделей

### Seeds (исходные данные)

| Файл | Строк | Описание |
|---|---|---|
| `raw_customers.csv` | 6 | Покупатели: id, имя, фамилия, телефон, баллы лояльности, дата регистрации |
| `raw_orders.csv` | 12 | Заказы: id, id покупателя, id магазина, id товара, дата, количество |
| `raw_products.csv` | 7 | Товары: id, название, категория, цена, объём (мл) |
| `raw_stores.csv` | 3 | Кофейни: id, название, город, адрес, дата открытия |

### Staging-слой — типизация и стандартизация

**`stg_customers.sql`** — добавление вычисляемого поля `full_name` и типизация:
```sql
with source as (
    select * from {{ ref('raw_customers') }}
)
select
    customer_id,
    first_name,
    last_name,
    first_name || ' ' || last_name as full_name,
    phone,
    loyalty_points::integer as loyalty_points,
    registration_date::date as registration_date
from source
```

**`stg_orders.sql`** — типизация даты и числовых полей:
```sql
with source as (
    select * from {{ ref('raw_orders') }}
)
select
    order_id,
    customer_id,
    store_id,
    product_id,
    order_date::date as order_date,
    quantity::integer as quantity
from source
```

**`stg_products.sql`** — явная типизация цены и объёма:
```sql
with source as (
    select * from {{ ref('raw_products') }}
)
select
    product_id,
    product_name,
    category,
    price::decimal(10,2) as price,
    size_ml::integer as size_ml
from source
```

**`stg_stores.sql`** — типизация даты открытия:
```sql
with source as (
    select * from {{ ref('raw_stores') }}
)
select
    store_id,
    store_name,
    city,
    address,
    opening_date::date as opening_date
from source
```

### Mart-слой — витрины данных

**`dim_customers.sql`** — измерение покупателей:
```sql
select
    customer_id,
    full_name as customer_name,
    phone,
    loyalty_points,
    registration_date
from {{ ref('stg_customers') }}
```

**`dim_products.sql`** — измерение товаров:
```sql
select
    product_id,
    product_name,
    category,
    price,
    size_ml
from {{ ref('stg_products') }}
```

**`dim_stores.sql`** — измерение кофеен:
```sql
select
    store_id,
    store_name,
    city,
    address,
    opening_date
from {{ ref('stg_stores') }}
```

**`dim_date.sql`** — измерение дат (извлекается из таблицы заказов):
```sql
with order_dates as (
    select distinct order_date from {{ ref('stg_orders') }}
)
select
    row_number() over (order by order_date) as date_id,
    order_date as full_date,
    extract(year from order_date) as year,
    extract(month from order_date) as month,
    extract(day from order_date) as day,
    extract(dow from order_date) as day_of_week
from order_dates
```

**`fct_orders.sql`** — фактовая таблица заказов с расчётом суммы:
```sql
with orders as (
    select * from {{ ref('stg_orders') }}
),
products as (
    select * from {{ ref('stg_products') }}
)
select
    o.order_id,
    o.customer_id,
    o.store_id,
    o.product_id,
    o.order_date,
    o.quantity,
    p.price as unit_price,
    o.quantity * p.price as total_amount,
    p.category as product_category
from orders o
join products p on o.product_id = p.product_id
```

### Тесты качества данных (`schema.yml`)

| Модель | Поле | Тесты |
|---|---|---|
| `dim_customers` | `customer_id` | unique, not_null |
| `dim_customers` | `phone` | unique |
| `dim_products` | `product_id` | unique, not_null |
| `dim_products` | `price` | not_null |
| `dim_stores` | `store_id` | unique, not_null |
| `fct_orders` | `order_id` | unique, not_null |
| `fct_orders` | `total_amount` | not_null |

Итого: **11 тестов**.

---

## Шаги выполнения

### 1. Установка dbt

```bash
# Создание виртуального окружения
python3 -m venv ~/dbt_coffee/venv
source ~/dbt_coffee/venv/bin/activate

# Установка dbt с адаптером DuckDB
pip install dbt-duckdb

# Инициализация проекта
cd ~/dbt_coffee
dbt init coffee_mart
```

### 2. Загрузка seed-данных

```bash
cd ~/dbt_coffee/coffee_mart
dbt seed
```

Результат:

```
Done. PASS=4 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=4
```

Загружено:
- `main.raw_customers` — INSERT 6 строк
- `main.raw_orders` — INSERT 12 строк
- `main.raw_products` — INSERT 7 строк
- `main.raw_stores` — INSERT 3 строки

### 3. Запуск моделей

```bash
dbt run
```

Результат:

```
Done. PASS=9 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=9
```

Порядок выполнения (с учётом зависимостей):
1. `stg_customers`, `stg_orders`, `stg_products`, `stg_stores` — staging views
2. `dim_customers`, `dim_date`, `dim_products`, `dim_stores` — mart tables
3. `fct_orders` — фактовая таблица

### 4. Запуск тестов

```bash
dbt test
```

Результат:

```
Done. PASS=11 WARN=0 ERROR=0 SKIP=0 NO-OP=0 TOTAL=11
```

Все 11 тестов прошли успешно:
- `not_null_dim_customers_customer_id`
- `not_null_dim_products_price`
- `not_null_dim_products_product_id`
- `not_null_dim_stores_store_id`
- `not_null_fct_orders_order_id`
- `not_null_fct_orders_total_amount`
- `unique_dim_customers_customer_id`
- `unique_dim_customers_phone`
- `unique_dim_products_product_id`
- `unique_dim_stores_store_id`
- `unique_fct_orders_order_id`

### 5. Автоматизация по расписанию (cron)

```bash
# Создание скрипта запуска
cat > ~/dbt_coffee/run_dbt.sh << 'EOF'
#!/bin/bash
source ~/dbt_coffee/venv/bin/activate
cd ~/dbt_coffee/coffee_mart
dbt seed
dbt run
dbt test
EOF
chmod +x ~/dbt_coffee/run_dbt.sh

# Добавление в cron (запуск каждый день в 02:00)
crontab -e
# 0 2 * * * /bin/bash ~/dbt_coffee/run_dbt.sh >> ~/dbt_coffee/logs/cron.log 2>&1
```

---

## Скриншоты выполнения

### dbt seed + начало dbt run

Загрузка 4 seed-файлов и запуск выполнения 9 моделей:

![dbt seed и начало dbt run](screenshots/3_dbt_seed.png)

### dbt run (9 моделей — все OK) + начало dbt test

Все 9 моделей успешно созданы, запуск тестов:

![dbt run и начало dbt test](screenshots/2_dbr_run.png)

### dbt test (11 тестов — все PASS)

Все тесты качества данных прошли успешно:

![dbt test](screenshots/1_dbt_test.png)

---

## Результаты

В результате выполнения лабораторной работы:

1. **Развёрнуто** приложение dbt с адаптером DuckDB на Ubuntu 24.04
2. **Разработаны** SQL-скрипты витрины данных по двухслойной схеме staging → marts:
   - 4 staging-модели (views) — стандартизация и типизация исходных данных
   - 5 mart-моделей (tables) — 4 измерения + 1 фактовая таблица заказов с расчётом суммы и категорией товара
3. **Настроены** автоматические тесты качества (11 тестов — все PASS)
4. **Настроен** запуск пайплайна по расписанию через cron (`dbt seed → dbt run → dbt test`)

---

## Полезные команды dbt

| Команда | Описание |
|---|---|
| `dbt seed` | Загрузка CSV-данных в БД |
| `dbt run` | Запуск всех моделей |
| `dbt test` | Запуск тестов качества |
| `dbt run --select staging` | Запуск только staging-моделей |
| `dbt run --select +fct_orders` | Запуск модели и всех её зависимостей |
| `dbt docs generate && dbt docs serve` | Генерация и просмотр документации |