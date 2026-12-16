-- Golden question: "How many orders did each market segment place in 1997?"
-- Any row returned is a mismatch between the semantic view and the marts.

with

semantic_answer as (

    select
        market_segment,
        order_count
    from
        semantic_view(
            {{ ref('sv_revenue') }}
            dimensions customers.market_segment, orders.order_year
            metrics orders.order_count
        )
    where order_year = 1997

),

direct_answer as (

    select
        dim_customers.market_segment,
        count(fct_orders.order_id) as order_count
    from {{ ref('fct_orders') }} as fct_orders
    inner join {{ ref('dim_customers') }} as dim_customers
        on fct_orders.customer_id = dim_customers.customer_id
    where year(fct_orders.ordered_date) = 1997
    group by dim_customers.market_segment

)

select
    coalesce(semantic_answer.market_segment, direct_answer.market_segment)
        as market_segment,
    semantic_answer.order_count as semantic_order_count,
    direct_answer.order_count as direct_order_count

from semantic_answer
full outer join direct_answer
    on semantic_answer.market_segment = direct_answer.market_segment
where
    semantic_answer.market_segment is null
    or direct_answer.market_segment is null
    or semantic_answer.order_count != direct_answer.order_count
