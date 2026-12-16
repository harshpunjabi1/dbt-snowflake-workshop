{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_line_key',
        on_schema_change='append_new_columns'
    )
}}

with

{% if is_incremental() %}
    -- Reprocess a lookback window so late-arriving rows are picked up.
    reload_window as (

        select dateadd(day, -{{ var('lookback_days') }}, max(shipped_date)) as reload_from_date
        from {{ this }}

    ),
{% endif %}

line_items as (

    select lineitem.*
    from {{ ref('stg_tpch__lineitem') }} as lineitem

    {% if is_incremental() %}
        inner join reload_window
            on lineitem.shipped_date >= reload_window.reload_from_date
    {% endif %}

),

orders as (

    select
        order_id,
        customer_id,
        ordered_date

    from {{ ref('stg_tpch__orders') }}

),

final as (

    select
        {{ dbt_utils.generate_surrogate_key(['line_items.order_id', 'line_items.line_number']) }}
            as order_line_key,
        line_items.order_id,
        line_items.line_number,
        orders.customer_id,
        line_items.part_id,
        orders.ordered_date,
        line_items.shipped_date,
        line_items.ship_mode,
        line_items.return_flag = 'R' as is_returned,
        line_items.quantity,
        line_items.gross_amount_usd,
        line_items.discount_rate,
        cast(
            line_items.gross_amount_usd * (1 - line_items.discount_rate)
            as number(12, 2)
        ) as net_amount_usd,
        cast(
            line_items.gross_amount_usd
            * (1 - line_items.discount_rate)
            * (1 + line_items.tax_rate)
            as number(12, 2)
        ) as net_amount_with_tax_usd

    from line_items
    inner join orders
        on line_items.order_id = orders.order_id

)

select * from final
