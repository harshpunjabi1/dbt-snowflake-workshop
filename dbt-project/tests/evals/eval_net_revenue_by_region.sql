-- Golden question: "What was net revenue by region in 1995?"
-- The semantic view (what the AI agent queries) must give the same answer as
-- the marts queried directly. Any row returned is a mismatch and fails CI.

with

semantic_answer as (

    select
        region,
        net_revenue
    from
        semantic_view(
            {{ ref('sv_revenue') }}
            dimensions customers.region, orders.order_year
            metrics orders.net_revenue
        )
    where order_year = 1995

),

direct_answer as (

    select
        dim_customers.region_name as region,
        sum(fct_orders.net_amount_usd) as net_revenue
    from {{ ref('fct_orders') }} as fct_orders
    inner join {{ ref('dim_customers') }} as dim_customers
        on fct_orders.customer_id = dim_customers.customer_id
    where year(fct_orders.ordered_date) = 1995
    group by dim_customers.region_name

)

select
    coalesce(semantic_answer.region, direct_answer.region) as region,
    semantic_answer.net_revenue as semantic_net_revenue,
    direct_answer.net_revenue as direct_net_revenue

from semantic_answer
full outer join direct_answer
    on semantic_answer.region = direct_answer.region
where
    semantic_answer.region is null
    or direct_answer.region is null
    or abs(semantic_answer.net_revenue - direct_answer.net_revenue) > 0.01
