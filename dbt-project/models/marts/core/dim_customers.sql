{{ config(contract={'enforced': true}) }}

with

customers as (

    select * from {{ ref('int_customers_with_geography') }}

),

final as (

    select
        cast(customer_id as number(38, 0)) as customer_id,
        cast(customer_name as varchar) as customer_name,
        cast(market_segment as varchar) as market_segment,
        cast(nation_name as varchar) as nation_name,
        cast(region_name as varchar) as region_name,
        cast(account_balance_usd as number(12, 2)) as account_balance_usd

    from customers

)

select * from final
