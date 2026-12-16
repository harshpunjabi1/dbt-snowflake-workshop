-- Lab 4, Part 6: zero-copy clone. Replace <USER>.
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;

-- Clone your "production" schema (built by the deploy workflow) into a test schema.
create or replace schema quicklabs_<USER>_db.marts_clone_test
    clone quicklabs_<USER>_db.marts;

-- Instant, and no new storage yet:
select table_name, active_bytes
from quicklabs_<USER>_db.information_schema.table_storage_metrics
where table_schema = 'MARTS_CLONE_TEST';

-- Change the clone; production is untouched.
delete from quicklabs_<USER>_db.marts_clone_test.fct_orders where order_status_code = 'O';
select count(*) from quicklabs_<USER>_db.marts.fct_orders;               -- unchanged
select count(*) from quicklabs_<USER>_db.marts_clone_test.fct_orders;    -- fewer rows

-- Clean up
drop schema quicklabs_<USER>_db.marts_clone_test;
