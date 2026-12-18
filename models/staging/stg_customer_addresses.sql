{{ config(materialized='view') }}

select
    *
from {{ source('raw', 'customer_addresses') }}
