{{ config(materialized='view') }}

select
    *
from {{ source('raw', 'marketing_campaigns') }}
