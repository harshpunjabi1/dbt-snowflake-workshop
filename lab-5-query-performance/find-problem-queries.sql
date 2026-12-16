-- Find the queries worth fixing, across the account, last 7 days.
-- SNOWFLAKE.ACCOUNT_USAGE views lag by up to about 45 minutes.

-- 1. Spilling: memory ran out. Remote spill is the expensive kind.
select
    query_id,
    query_tag,
    warehouse_name,
    warehouse_size,
    total_elapsed_time / 1000 as seconds,
    bytes_spilled_to_local_storage / power(1024, 3) as gb_spilled_local,
    bytes_spilled_to_remote_storage / power(1024, 3) as gb_spilled_remote
from snowflake.account_usage.query_history
where start_time >= dateadd(day, -7, current_timestamp())
    and (bytes_spilled_to_local_storage > 0 or bytes_spilled_to_remote_storage > 0)
order by bytes_spilled_to_remote_storage desc, bytes_spilled_to_local_storage desc
limit 20;

-- 2. Poor pruning: large scans that read almost every partition.
select
    query_id,
    query_tag,
    warehouse_name,
    partitions_scanned,
    partitions_total,
    round(partitions_scanned / nullif(partitions_total, 0) * 100, 1) as pct_scanned,
    total_elapsed_time / 1000 as seconds
from snowflake.account_usage.query_history
where start_time >= dateadd(day, -7, current_timestamp())
    and partitions_total > 1000
    and partitions_scanned / nullif(partitions_total, 0) > 0.8
order by partitions_scanned desc
limit 20;

-- 3. Possible exploding joins: very large outputs
-- (rows_produced is the final output; compare with the Join node in the profile to confirm).
select
    query_id,
    query_tag,
    rows_produced,
    bytes_scanned / power(1024, 3) as gb_scanned,
    total_elapsed_time / 1000 as seconds
from snowflake.account_usage.query_history
where start_time >= dateadd(day, -7, current_timestamp())
    and rows_produced > 100000000
order by rows_produced desc
limit 20;

-- 4. Queueing: the warehouse was too busy (consider multi-cluster, not a bigger size).
select
    warehouse_name,
    count(*) as queries,
    sum(queued_overload_time) / 1000 as seconds_queued
from snowflake.account_usage.query_history
where start_time >= dateadd(day, -7, current_timestamp())
    and queued_overload_time > 0
group by warehouse_name
order by seconds_queued desc;
