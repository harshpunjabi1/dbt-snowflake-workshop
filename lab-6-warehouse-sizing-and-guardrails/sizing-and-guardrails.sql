-- Lab 6. Replace <USER>.
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;

-- =====================================================================
-- Part 1: price each dbt run you made at each size
-- Run after the three dbt runs in the student guide.
-- =====================================================================
select
    start_time,
    query_tag,
    warehouse_size,
    total_elapsed_time / 1000 as seconds,
    case warehouse_size
        when 'X-Small' then 1
        when 'Small' then 2
        when 'Medium' then 4
        when 'Large' then 8
        when 'X-Large' then 16
    end as credits_per_hour,
    round(credits_per_hour * total_elapsed_time / 1000 / 3600, 4) as estimated_credits
from table(information_schema.query_history_by_warehouse(
    warehouse_name => 'QUICKLABS_<USER>_WH',
    result_limit => 500
))
where query_tag = 'dbt:fct_order_lines'
    and query_type in ('CREATE_TABLE_AS_SELECT', 'MERGE', 'INSERT')
order by start_time desc;
-- This estimate assumes nothing else ran on the warehouse at the same time.
-- Lab 7 uses Snowflake's own per-query attribution instead.

-- Put the warehouse back to XS
alter warehouse quicklabs_<USER>_wh set warehouse_size = xsmall;

-- =====================================================================
-- Part 3: statement timeout
-- =====================================================================
alter session set statement_timeout_in_seconds = 10;

-- Counts 10 billion generated rows: cannot finish in 10 seconds.
select count(*) from table(generator(rowcount => 10000000000));

alter session unset statement_timeout_in_seconds;

-- When a timeout is set on both the warehouse and the session (or user, or account),
-- Snowflake enforces the lower of the two.
show parameters like 'statement_timeout_in_seconds' in warehouse quicklabs_<USER>_wh;
show parameters like 'statement_timeout_in_seconds' in account;

-- =====================================================================
-- Part 4: resource monitor
-- =====================================================================
show resource monitors like 'QUICKLABS_<USER>%';
-- used_credits vs credit_quota, and the trigger thresholds

-- Your agent warehouse: tighter limits for Lab 9
show parameters like '%timeout%' in warehouse quicklabs_<USER>_agent_wh;

-- =====================================================================
-- Part 5: warehouse spend by day (ACCOUNT_USAGE lags up to 3 hours)
-- =====================================================================
select
    to_date(start_time) as usage_date,
    warehouse_name,
    sum(credits_used_compute) as compute_credits,
    sum(credits_used_cloud_services) as cloud_services_credits
from snowflake.account_usage.warehouse_metering_history
where warehouse_name like 'QUICKLABS_<USER>%'
    and start_time >= dateadd(day, -7, current_timestamp())
group by 1, 2
order by 1 desc, 2;
