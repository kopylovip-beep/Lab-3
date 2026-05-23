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
