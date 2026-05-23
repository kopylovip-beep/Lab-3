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
