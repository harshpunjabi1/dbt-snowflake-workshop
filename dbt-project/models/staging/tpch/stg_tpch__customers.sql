with

source as (

    select * from {{ source('tpch', 'customer') }}

),

renamed as (

    select
        c_custkey as customer_id,
        c_nationkey as nation_id,
        c_name as customer_name,
        c_mktsegment as market_segment,
        cast(c_acctbal as number(12, 2)) as account_balance_usd

    from source

)

select * from renamed
