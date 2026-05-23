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
