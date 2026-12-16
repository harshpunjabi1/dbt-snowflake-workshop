{#
    copy_grants keeps the agent role's SELECT grant (Lab 9) when dbt rebuilds the view.
#}
{{ config(materialized='semantic_view', copy_grants=true) }}

tables (
    orders as {{ ref('fct_orders') }}
        primary key (order_id)
        with synonyms ('sales orders')
        comment = 'One row per order',
    customers as {{ ref('dim_customers') }}
        primary key (customer_id)
        comment = 'One row per customer'
)

relationships (
    orders_to_customers as orders (customer_id) references customers
)

facts (
    orders.net_amount as net_amount_usd
        comment = 'Order revenue after discount, before tax, USD'
)

dimensions (
    orders.ordered_date as ordered_date
        comment = 'Date the order was placed',
    orders.order_year as year(ordered_date)
        comment = 'Calendar year the order was placed',
    customers.region as region_name
        with synonyms = ('territory', 'market region')
        comment = 'AFRICA, AMERICA, ASIA, EUROPE or MIDDLE EAST',
    customers.nation as nation_name
        with synonyms = ('country'),
    customers.market_segment as market_segment
        with synonyms = ('segment', 'industry')
)

metrics (
    orders.net_revenue as sum(orders.net_amount)
        with synonyms = ('revenue', 'sales')
        comment = 'Revenue after discount, before tax, USD. Default meaning of revenue.',
    orders.order_count as count(orders.order_id)
        comment = 'Number of orders',
    orders.average_order_value as avg(orders.net_amount)
        with synonyms = ('AOV')
        comment = 'Average net revenue per order, USD'
)

comment = 'Governed revenue metrics for BI tools and AI agents. Deployed by dbt.'
