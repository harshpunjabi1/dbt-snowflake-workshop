{{ config(contract={'enforced': true}) }}

with

orders as (

    select * from {{ ref('stg_tpch__orders') }}

),

order_lines as (

    select
        order_id,
        count(*) as line_count,
        sum(net_amount_usd) as net_amount_usd,
        sum(net_amount_with_tax_usd) as net_amount_with_tax_usd

    from {{ ref('fct_order_lines') }}
    group by order_id

),

final as (

    select
        cast(orders.order_id as number(38, 0)) as order_id,
        cast(orders.customer_id as number(38, 0)) as customer_id,
        cast(orders.ordered_date as date) as ordered_date,
        cast(orders.order_status_code as varchar) as order_status_code,
        cast(orders.order_priority as varchar) as order_priority,
        cast(order_lines.line_count as number(38, 0)) as line_count,
        cast(order_lines.net_amount_usd as number(14, 2)) as net_amount_usd,
        cast(order_lines.net_amount_with_tax_usd as number(14, 2))
            as net_amount_with_tax_usd

    from orders
    inner join order_lines
        on orders.order_id = order_lines.order_id

)

select * from final
