select
    store_id,
    store_name,
    city,
    address,
    opening_date
from {{ ref('stg_stores') }}
