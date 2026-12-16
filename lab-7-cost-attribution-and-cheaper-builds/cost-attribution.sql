-- Lab 7. Replace <USER>.
-- ACCOUNT_USAGE views lag: METERING up to 3 hours, QUERY_ATTRIBUTION_HISTORY up to about 8 hours.
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;

-- =====================================================================
-- 1. Spend baseline: where the credits go, by service, last 30 days
-- =====================================================================
select
    service_type,
    round(sum(credits_used_compute), 2) as compute_credits,
    round(sum(credits_used_cloud_services), 2) as cloud_services_credits,
    round(sum(credits_adjustment_cloud_services), 2) as cloud_services_adjustment,
    round(sum(credits_billed), 2) as credits_billed
from snowflake.account_usage.metering_daily_history
where usage_date >= dateadd(day, -30, current_date())
group by service_type
order by credits_billed desc;

-- =====================================================================
-- 2. Cost per dbt model (query tag set by macros/set_query_tag.sql)
-- =====================================================================
select
    query_tag as dbt_model,
    count(*) as queries,
    round(sum(credits_attributed_compute), 4) as compute_credits,
    round(sum(coalesce(credits_used_query_acceleration, 0)), 4) as qas_credits
from snowflake.account_usage.query_attribution_history
where start_time >= dateadd(day, -30, current_timestamp())
    and query_tag like 'dbt:%'
group by query_tag
order by compute_credits desc
limit 25;

-- =====================================================================
-- 3. Cost per user (who or what is spending)
-- =====================================================================
select
    user_name,
    warehouse_name,
    round(sum(credits_attributed_compute), 4) as compute_credits
from snowflake.account_usage.query_attribution_history
where start_time >= dateadd(day, -30, current_timestamp())
group by user_name, warehouse_name
order by compute_credits desc
limit 25;

-- =====================================================================
-- 4. Idle cost: credits billed for a warehouse minus credits attributed to its queries
-- =====================================================================
with billed as (

    select warehouse_name, sum(credits_used_compute) as billed_credits
    from snowflake.account_usage.warehouse_metering_history
    where start_time >= dateadd(day, -30, current_timestamp())
    group by warehouse_name

),

attributed as (

    select warehouse_name, sum(credits_attributed_compute) as attributed_credits
    from snowflake.account_usage.query_attribution_history
    where start_time >= dateadd(day, -30, current_timestamp())
    group by warehouse_name

)

select
    billed.warehouse_name,
    round(billed.billed_credits, 2) as billed_credits,
    round(coalesce(attributed.attributed_credits, 0), 2) as attributed_credits,
    round(1 - coalesce(attributed.attributed_credits, 0) / nullif(billed.billed_credits, 0), 3) as idle_share
from billed
left join attributed
    on billed.warehouse_name = attributed.warehouse_name
order by billed.billed_credits desc;

-- =====================================================================
-- 5. Live estimate for today's runs (no lag): full refresh vs incremental
-- =====================================================================
select
    start_time,
    query_type,
    warehouse_size,
    rows_inserted,
    rows_updated,
    total_elapsed_time / 1000 as seconds,
    case warehouse_size
        when 'X-Small' then 1 when 'Small' then 2 when 'Medium' then 4 when 'Large' then 8
    end * total_elapsed_time / 1000 / 3600 as estimated_credits
from table(information_schema.query_history_by_warehouse(
    warehouse_name => 'QUICKLABS_<USER>_WH',
    result_limit => 500
))
where query_tag = 'dbt:fct_order_lines'
    and query_type in ('CREATE_TABLE_AS_SELECT', 'MERGE')
order by start_time desc
limit 10;

-- =====================================================================
-- 6. Storage: what your tables keep in Time Travel and Fail-safe
-- =====================================================================
select
    table_schema,
    table_name,
    is_transient,
    round(active_bytes / power(1024, 3), 3) as active_gb,
    round(time_travel_bytes / power(1024, 3), 3) as time_travel_gb,
    round(failsafe_bytes / power(1024, 3), 3) as failsafe_gb
from quicklabs_<USER>_db.information_schema.table_storage_metrics
where deleted = false
order by active_bytes desc;

-- Rebuildable schemas do not need more than 1 day of Time Travel
alter schema quicklabs_<USER>_db.dbt_<USER>_marts set data_retention_time_in_days = 1;

-- =====================================================================
-- 7. Marts nobody reads (Enterprise Edition: ACCESS_HISTORY), last 90 days
-- Reads by dbt itself count too: exclude your dbt service user in a real account.
-- =====================================================================
with reads as (

    select
        upper(objects.value:"objectName"::string) as object_name,
        max(access_history.query_start_time) as last_read_at
    from snowflake.account_usage.access_history as access_history,
        lateral flatten(input => access_history.base_objects_accessed) as objects
    where access_history.query_start_time >= dateadd(day, -90, current_timestamp())
    group by 1

)

select
    tables.table_catalog || '.' || tables.table_schema || '.' || tables.table_name as table_full_name,
    tables.row_count,
    round(tables.bytes / power(1024, 3), 3) as gb,
    reads.last_read_at
from snowflake.account_usage.tables as tables
left join reads
    on reads.object_name = tables.table_catalog || '.' || tables.table_schema || '.' || tables.table_name
where tables.deleted is null
    and tables.table_catalog = 'QUICKLABS_<USER>_DB'
    and tables.table_schema ilike '%MARTS%'
order by reads.last_read_at nulls first;

-- =====================================================================
-- 8. Stale dev and CI schemas (untouched for 30 days)
-- =====================================================================
select catalog_name, schema_name, last_altered
from quicklabs_<USER>_db.information_schema.schemata
where (startswith(schema_name, 'DBT_') or startswith(schema_name, 'PR_'))
    and last_altered < dateadd(day, -30, current_timestamp())
order by last_altered;
