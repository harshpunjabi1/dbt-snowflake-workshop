-- Reference: warehouse standard for a real account. Run as a role with
-- CREATE WAREHOUSE and resource monitor privileges (usually SYSADMIN + ACCOUNTADMIN).
-- Adjust quotas to your own spend. Multi-cluster requires Enterprise Edition.

create warehouse if not exists transform_wh
    warehouse_size = xsmall
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 3600
    statement_queued_timeout_in_seconds = 1800
    comment = 'dbt prod and CI';

create warehouse if not exists transform_l_wh
    warehouse_size = large
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 3600
    statement_queued_timeout_in_seconds = 1800
    comment = 'Only dbt models configured with snowflake_warehouse';

create warehouse if not exists bi_wh
    warehouse_size = small
    min_cluster_count = 1
    max_cluster_count = 3
    scaling_policy = standard
    auto_suspend = 300
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 900
    statement_queued_timeout_in_seconds = 300
    comment = 'Dashboards';

create warehouse if not exists ai_wh
    warehouse_size = xsmall
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 120
    statement_queued_timeout_in_seconds = 60
    comment = 'AI agents only';

create warehouse if not exists dev_wh
    warehouse_size = xsmall
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 900
    statement_queued_timeout_in_seconds = 300
    comment = 'Developers';

use role accountadmin;

create resource monitor if not exists rm_transform with credit_quota = 300 frequency = monthly
    start_timestamp = immediately
    triggers on 75 percent do notify on 100 percent do suspend on 110 percent do suspend_immediate;
alter warehouse transform_wh set resource_monitor = rm_transform;

create resource monitor if not exists rm_transform_l with credit_quota = 200 frequency = monthly
    start_timestamp = immediately
    triggers on 75 percent do notify on 100 percent do suspend on 110 percent do suspend_immediate;
alter warehouse transform_l_wh set resource_monitor = rm_transform_l;

create resource monitor if not exists rm_bi with credit_quota = 200 frequency = monthly
    start_timestamp = immediately
    triggers on 75 percent do notify on 100 percent do suspend on 110 percent do suspend_immediate;
alter warehouse bi_wh set resource_monitor = rm_bi;

create resource monitor if not exists rm_ai with credit_quota = 5 frequency = daily
    start_timestamp = immediately
    triggers on 75 percent do notify on 100 percent do suspend_immediate;
alter warehouse ai_wh set resource_monitor = rm_ai;

create resource monitor if not exists rm_dev with credit_quota = 50 frequency = monthly
    start_timestamp = immediately
    triggers on 75 percent do notify on 100 percent do suspend on 110 percent do suspend_immediate;
alter warehouse dev_wh set resource_monitor = rm_dev;
