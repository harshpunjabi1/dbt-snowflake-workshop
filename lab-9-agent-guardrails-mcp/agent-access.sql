-- Lab 9. Replace <USER> everywhere (including inside the MCP specification).
use role quicklabs_<USER>_role;
use warehouse quicklabs_<USER>_wh;

-- =====================================================================
-- Part 1: what the agent may read: the semantic view, nothing else
-- =====================================================================
create schema if not exists quicklabs_<USER>_db.agents;

grant usage on database quicklabs_<USER>_db to role quicklabs_<USER>_agent_role;
grant usage on schema quicklabs_<USER>_db.dbt_<USER>_semantic to role quicklabs_<USER>_agent_role;
grant usage on schema quicklabs_<USER>_db.agents to role quicklabs_<USER>_agent_role;
grant select on semantic view quicklabs_<USER>_db.dbt_<USER>_semantic.sv_revenue
    to role quicklabs_<USER>_agent_role;
grant usage on warehouse quicklabs_<USER>_agent_wh to role quicklabs_<USER>_agent_role;

-- Let yourself switch into the agent role to test it
grant role quicklabs_<USER>_agent_role to role quicklabs_<USER>_role;

-- =====================================================================
-- Part 2: prove the boundary as the agent
-- =====================================================================
use role quicklabs_<USER>_agent_role;
use warehouse quicklabs_<USER>_agent_wh;

-- Works: governed metric through the semantic view
select *
from semantic_view(
    quicklabs_<USER>_db.dbt_<USER>_semantic.sv_revenue
    dimensions customers.region
    metrics orders.net_revenue
);

-- Fails: the agent cannot read marts, staging or raw data directly
select * from quicklabs_<USER>_db.dbt_<USER>_marts.fct_orders limit 1;
select * from snowflake_sample_data.tpch_sf1.customer limit 1;

-- Fails after 120 seconds at most: the agent warehouse's statement timeout
-- (cancel it yourself after a few seconds; the point is the limit exists)
show parameters like 'statement_timeout_in_seconds' in warehouse quicklabs_<USER>_agent_wh;

use role quicklabs_<USER>_role;

-- =====================================================================
-- Part 3: the MCP server
-- =====================================================================
create or replace mcp server quicklabs_<USER>_db.agents.revenue_mcp
from specification $$
tools:
  - name: "revenue-analyst"
    type: "CORTEX_ANALYST_MESSAGE"
    identifier: "QUICKLABS_<USER>_DB.DBT_<USER>_SEMANTIC.SV_REVENUE"
    title: "Revenue semantic view"
    description: "Answers questions about net revenue, order count and average order value by region, nation, market segment, date and year. Use this tool first for any revenue or order question."
  - name: "sql-readonly"
    type: "SYSTEM_EXECUTE_SQL"
    title: "Read-only SQL"
    description: "Runs read-only SQL. Only the revenue semantic view is readable. Use only when the revenue-analyst tool cannot answer, and always aggregate."
    config:
      read_only: true
      query_timeout: 60
      warehouse: "QUICKLABS_<USER>_AGENT_WH"
$$;

grant usage on mcp server quicklabs_<USER>_db.agents.revenue_mcp
    to role quicklabs_<USER>_agent_role;

show mcp servers in schema quicklabs_<USER>_db.agents;

-- =====================================================================
-- Part 4: an access token for the agent user, locked to the agent role, valid 7 days
-- Copy token_secret from the result now: it is shown only once.
-- =====================================================================
alter user quicklabs_<USER>_agent add programmatic access token claude_mcp
    role_restriction = 'QUICKLABS_<USER>_AGENT_ROLE'
    days_to_expiry = 7
    comment = 'Workshop: Claude Code via Snowflake MCP';

show user programmatic access tokens for user quicklabs_<USER>_agent;

-- Your MCP endpoint (copy the result):
select 'https://' || lower(current_organization_name()) || '-' || lower(replace(current_account_name(), '_', '-'))
    || '.snowflakecomputing.com/api/v2/databases/QUICKLABS_<USER>_DB/schemas/AGENTS/mcp-servers/REVENUE_MCP'
    as mcp_endpoint;

-- =====================================================================
-- Part 6: what the agent actually ran (Query History, no lag)
-- =====================================================================
select start_time, query_type, execution_status, error_message,
       total_elapsed_time / 1000 as seconds, rows_produced, query_text
from table(information_schema.query_history_by_user(
    user_name => 'QUICKLABS_<USER>_AGENT',
    result_limit => 100
))
order by start_time desc;

-- Revoke the token when done
-- alter user quicklabs_<USER>_agent remove programmatic access token claude_mcp;
