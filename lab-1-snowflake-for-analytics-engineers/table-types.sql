-- Lab 1, Part 3: table types. Run in a Snowsight worksheet.
-- Replace <USER> with your username slug.
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;
create schema if not exists quicklabs_<USER>_db.lab1;
use schema quicklabs_<USER>_db.lab1;

-- 3.1 One of each
create or replace table orders_permanent as
select * from snowflake_sample_data.tpch_sf1.orders limit 1000;

create or replace transient table orders_transient as
select * from snowflake_sample_data.tpch_sf1.orders limit 1000;

create or replace temporary table orders_temporary as
select * from snowflake_sample_data.tpch_sf1.orders limit 1000;

-- 3.2 Compare: look at the "kind" and "retention_time" columns
show tables in schema quicklabs_<USER>_db.lab1;

-- 3.3 Time Travel limits
alter table orders_permanent set data_retention_time_in_days = 7;   -- works on Enterprise
alter table orders_transient set data_retention_time_in_days = 7;   -- fails: transient max is 1

-- 3.4 Time Travel in action
delete from orders_transient where o_orderstatus = 'F';
select count(*) from orders_transient;
select count(*) from orders_transient at (offset => -60);           -- the table one minute ago

-- 3.5 Storage that Time Travel and Fail-safe keep (may take a while to populate)
select
    table_name,
    is_transient,
    active_bytes,
    time_travel_bytes,
    failsafe_bytes
from quicklabs_<USER>_db.information_schema.table_storage_metrics
where table_schema = 'LAB1';
