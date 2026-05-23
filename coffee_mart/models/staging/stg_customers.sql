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
