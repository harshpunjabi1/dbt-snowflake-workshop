with

source as (

    select * from {{ source('tpch', 'orders') }}

),

renamed as (

    select
        o_orderkey as order_id,
        o_custkey as customer_id,
        o_orderstatus as order_status_code,
        o_orderpriority as order_priority,
        o_clerk as clerk_name,
        o_orderdate as ordered_date,
        cast(o_totalprice as number(12, 2)) as order_total_usd

    from source

)

select * from renamed
