{{ config(materialized='view') }}

select
    *,
    {{ dbt_utils.generate_surrogate_key(['product_id', 'warehouse']) }} as inventory_id
from {{ source('raw', 'inventory') }}
