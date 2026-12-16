-- Lab 10: what the agent costs. Replace <USER>.
-- ACCOUNT_USAGE views lag (minutes to hours). Run during class and again the next day.
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;

-- 1. Agent warehouse compute by day
select
    to_date(start_time) as usage_date,
    round(sum(credits_used_compute), 4) as agent_warehouse_credits
from snowflake.account_usage.warehouse_metering_history
where warehouse_name = 'QUICKLABS_<USER>_AGENT_WH'
    and start_time >= dateadd(day, -7, current_timestamp())
group by 1
order by 1 desc;

-- 2. Cortex Analyst: messages and credits by user
select
    username,
    sum(request_count) as messages,
    round(sum(credits), 4) as cortex_analyst_credits
from snowflake.account_usage.cortex_analyst_usage_history
where start_time >= dateadd(day, -7, current_timestamp())
group by username
order by cortex_analyst_credits desc;

-- 3. The agent's most expensive queries (query tag set on the agent user)
select
    start_time,
    query_type,
    round(credits_attributed_compute, 5) as credits,
    query_id
from snowflake.account_usage.query_attribution_history
where query_tag = 'agent:<USER>'
    and start_time >= dateadd(day, -7, current_timestamp())
order by credits desc
limit 20;

-- 4. Rows the agent pulled back: large results become large LLM token bills
select
    start_time,
    rows_produced,
    round(bytes_scanned / power(1024, 2), 1) as mb_scanned,
    total_elapsed_time / 1000 as seconds,
    left(query_text, 200) as query_start
from snowflake.account_usage.query_history
where query_tag = 'agent:<USER>'
    and start_time >= dateadd(day, -7, current_timestamp())
order by rows_produced desc
limit 20;

-- 5. Cost per answer: total agent credits / Cortex Analyst messages
with warehouse as (
    select sum(credits_used_compute) as credits
    from snowflake.account_usage.warehouse_metering_history
    where warehouse_name = 'QUICKLABS_<USER>_AGENT_WH'
        and start_time >= dateadd(day, -7, current_timestamp())
),

analyst as (
    select sum(credits) as credits, sum(request_count) as messages
    from snowflake.account_usage.cortex_analyst_usage_history
    where username = 'QUICKLABS_<USER>_AGENT'
        and start_time >= dateadd(day, -7, current_timestamp())
)

select
    round(coalesce(warehouse.credits, 0), 4) as warehouse_credits,
    round(coalesce(analyst.credits, 0), 4) as cortex_analyst_credits,
    analyst.messages,
    round((coalesce(warehouse.credits, 0) + coalesce(analyst.credits, 0)) / nullif(analyst.messages, 0), 5)
        as snowflake_credits_per_answer
from warehouse
cross join analyst;
-- LLM token spend for Claude itself is billed by Anthropic, not Snowflake:
-- read it from the Claude Console usage page (or your Claude plan's usage view) and add it.
