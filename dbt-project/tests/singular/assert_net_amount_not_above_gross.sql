-- Business rule: a discount can never increase revenue.
-- Returns failing rows; zero rows means the test passes.
select
    order_line_key,
    gross_amount_usd,
    net_amount_usd

from {{ ref('fct_order_lines') }}
where net_amount_usd > gross_amount_usd
