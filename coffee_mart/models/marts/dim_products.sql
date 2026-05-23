select
    product_id,
    product_name,
    category,
    price,
    size_ml
from {{ ref('stg_products') }}
