select
    customer_id,
    full_name as customer_name,
    phone,
    loyalty_points,
    registration_date
from {{ ref('stg_customers') }}
