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
