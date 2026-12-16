-- Weekly cost review: 30 minutes, one owner, same five checks every week.
-- Record the numbers in a shared sheet so trends are visible.
-- Thresholds are starting points; set your own after two or three weeks of data.

-- Check 1. Total spend this week vs last week, by service. Act if up more than 20%.
select
    service_type,
    round(sum(iff(usage_date >= dateadd(day, -7, current_date()), credits_billed, 0)), 2) as this_week,
    round(sum(iff(usage_date < dateadd(day, -7, current_date()), credits_billed, 0)), 2) as last_week
from snowflake.account_usage.metering_daily_history
where usage_date >= dateadd(day, -14, current_date())
group by service_type
order by this_week desc;

-- Check 2. Ten most expensive dbt models this week. Act on any new entry or any jump.
select
    query_tag as dbt_model,
    round(sum(credits_attributed_compute), 3) as credits
from snowflake.account_usage.query_attribution_history
where start_time >= dateadd(day, -7, current_timestamp())
    and query_tag like 'dbt:%'
group by query_tag
order by credits desc
limit 10;

-- Check 3. Idle share per warehouse. Act above 30%: shorten auto-suspend or consolidate.
with billed as (
    select warehouse_name, sum(credits_used_compute) as billed
    from snowflake.account_usage.warehouse_metering_history
    where start_time >= dateadd(day, -7, current_timestamp())
    group by warehouse_name
),

attributed as (
    select warehouse_name, sum(credits_attributed_compute) as attributed
    from snowflake.account_usage.query_attribution_history
    where start_time >= dateadd(day, -7, current_timestamp())
    group by warehouse_name
)

select
    billed.warehouse_name,
    round(billed.billed, 2) as billed_credits,
    round(1 - coalesce(attributed.attributed, 0) / nullif(billed.billed, 0), 3) as idle_share
from billed
left join attributed on billed.warehouse_name = attributed.warehouse_name
order by billed.billed desc;

-- Check 4. Queries that spilled to remote storage. Act on any repeat offender.
select
    query_tag,
    warehouse_size,
    count(*) as queries,
    round(sum(bytes_spilled_to_remote_storage) / power(1024, 3), 2) as gb_spilled_remote
from snowflake.account_usage.query_history
where start_time >= dateadd(day, -7, current_timestamp())
    and bytes_spilled_to_remote_storage > 0
group by query_tag, warehouse_size
order by gb_spilled_remote desc
limit 10;

-- Check 5. AI spend: agent warehouse plus Cortex services (Lab 10 has the full version).
select
    to_date(start_time) as usage_date,
    round(sum(credits_used_compute), 3) as agent_warehouse_credits
from snowflake.account_usage.warehouse_metering_history
where (warehouse_name ilike '%AGENT%' or warehouse_name = 'AI_WH')
    and start_time >= dateadd(day, -7, current_timestamp())
group by 1
order by 1 desc;
