-- Lab 5: query performance. Replace <USER>. Run one block at a time and open the
-- query profile after each query (Query details → Query profile).
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;
create schema if not exists quicklabs_<USER>_db.lab5;
use schema quicklabs_<USER>_db.lab5;
-- Turn off the result cache while measuring, so every run really executes.
alter session set use_cached_result = false;

-- =====================================================================
-- Part 1: same data, two layouts (60 million rows each, a few minutes on XS)
-- =====================================================================
create or replace transient table lineitem_by_date as
select * from snowflake_sample_data.tpch_sf10.lineitem
order by l_shipdate;

create or replace transient table lineitem_random as
select * from snowflake_sample_data.tpch_sf10.lineitem
order by random();

-- Part 2: the same filter on each. Compare "Partitions scanned" in the TableScan node.
select count(*), sum(l_extendedprice)
from lineitem_by_date
where l_shipdate >= '1995-01-01' and l_shipdate < '1995-02-01';

select count(*), sum(l_extendedprice)
from lineitem_random
where l_shipdate >= '1995-01-01' and l_shipdate < '1995-02-01';

-- Part 3: same question, filter column wrapped in a function. Compare partitions scanned with Part 2.
select count(*), sum(l_extendedprice)
from lineitem_by_date
where to_char(l_shipdate, 'YYYY-MM') = '1995-01';

-- Part 4: clustering depth: lower is better laid out for that column
select system$clustering_information('lineitem_by_date', '(l_shipdate)');
select system$clustering_information('lineitem_random', '(l_shipdate)');

-- =====================================================================
-- Part 5: an exploding join. Stops itself after 60 seconds.
-- =====================================================================
alter session set statement_timeout_in_seconds = 60;

-- Wrong grain: joins every order line to every other line of the same order (about 4x the rows).
select count(*)
from snowflake_sample_data.tpch_sf1.lineitem as a
inner join snowflake_sample_data.tpch_sf1.lineitem as b
    on a.l_orderkey = b.l_orderkey;
-- In the profile, compare rows into the Join node with rows out.

-- Right grain: join lines to their order.
select count(*)
from snowflake_sample_data.tpch_sf1.lineitem as l
inner join snowflake_sample_data.tpch_sf1.orders as o
    on l.l_orderkey = o.o_orderkey;

alter session unset statement_timeout_in_seconds;

-- =====================================================================
-- Part 6: caches
-- =====================================================================
alter session set use_cached_result = true;

-- 6.1 Run twice. The second run shows "Query result reuse" and takes no warehouse time.
select l_returnflag, count(*), sum(l_extendedprice)
from lineitem_by_date
group by l_returnflag;

-- 6.2 Metadata answer: no warehouse needed at all
select count(*) from lineitem_by_date;

-- 6.3 Warehouse cache: suspend, then rerun with the result cache off and compare
-- "Percentage scanned from cache" in the profile before and after the suspend.
alter session set use_cached_result = false;
select l_returnflag, count(*), avg(l_discount) from lineitem_by_date group by l_returnflag;
select l_returnflag, count(*), avg(l_discount) from lineitem_by_date group by l_returnflag;
alter warehouse quicklabs_<USER>_wh suspend;
select l_returnflag, count(*), avg(l_discount) from lineitem_by_date group by l_returnflag;
alter session set use_cached_result = true;

-- Clean up (keep lineitem_by_date if you want to reuse it in Lab 6)
drop table if exists lineitem_random;
