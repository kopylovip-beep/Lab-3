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
