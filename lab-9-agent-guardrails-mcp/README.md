# Lab 9: Agent Guardrails and MCP

The problem this session is built around: teams point Claude (or another agent) at Snowflake
through MCP with a powerful role, the agent runs unguarded ad hoc queries, and warehouse and LLM
costs blow up while answers drift. This lab sets up the agent the safe way and proves each limit holds.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-9.md](student-lab-9.md) | Give the agent its own identity, prove what it can and cannot read, stand up a read-only Snowflake-managed MCP server, connect Claude Code, try to break the limits |
| [agent-access.sql](agent-access.sql) | All SQL for the lab |

## What students will learn

- Agent identity: its own service user, role and warehouse
- Least privilege: the agent reads the semantic view, not marts, staging or raw data
- Snowflake's managed MCP server: a Cortex Analyst tool and a read-only SQL tool
- Hard limits: statement timeout, MCP query timeout, a daily credit cap that suspends immediately
- Programmatic access tokens restricted to one role, and OAuth for production
- Auditing every query the agent ran

## What goes wrong without guardrails

| Failure | Cause | Guardrail |
|---|---|---|
| Runaway cost | Agent scans large raw tables, retries, loops | Own XS warehouse, 120 s statement timeout, daily resource monitor that suspends immediately |
| Huge LLM bills | Agent pulls thousands of rows into its context | Semantic view returns aggregates; skill file sets row limits (Lab 10) |
| Confident wrong answers | Agent writes its own joins at the wrong grain | Semantic view is the agent's main tool; eval tests (Lab 8) |
| Data exposure | Agent role can read PII or raw data | Role reads the semantic view only; masking on sensitive columns |
| Writes or DDL | SQL tool not read-only | `read_only: true` on the SQL tool, and no write privileges on the role |
| No audit trail | Agent shares a human's login | Own service user with a query tag; Query History by user |

## The setup

| Object | Setting |
|---|---|
| Service user `QUICKLABS_<USER>_AGENT` | `TYPE = SERVICE`, no password, `QUERY_TAG = 'agent:<USER>'` |
| Role `QUICKLABS_<USER>_AGENT_ROLE` | USAGE on database, two schemas and the agent warehouse; SELECT on `SV_REVENUE` only; USAGE on the MCP server; `SNOWFLAKE.CORTEX_USER` |
| Warehouse `QUICKLABS_<USER>_AGENT_WH` | XS, auto-suspend 60 s, statement timeout 120 s, queued timeout 60 s, 2 credits a day then suspend immediately |
| MCP server `AGENTS.REVENUE_MCP` | Tool 1: `CORTEX_ANALYST_MESSAGE` on `SV_REVENUE`. Tool 2: `SYSTEM_EXECUTE_SQL` with `read_only: true`, `query_timeout: 60`, on the agent warehouse. |
| Access token | Restricted to the agent role, 7-day expiry |

Endpoint format:
`https://<org>-<account>.snowflakecomputing.com/api/v2/databases/<db>/schemas/<schema>/mcp-servers/<name>`

## Production differences

| Workshop | Production |
|---|---|
| Programmatic access token, no network policy (workshop authentication policy) | OAuth through a Snowflake security integration, or a token behind a network policy |
| Masking explained, not applied | Masking or projection policies on every PII column the agent's view touches, applied with tags or a dbt `post_hook` so rebuilds keep them |
| One agent, one semantic view | One role per agent use case; MCP servers and tools listed in an inventory with an owner |

## Standards from this lab

1. Every agent has its own service user, role and warehouse. No agent uses a human's login or a shared role.
2. Agent roles read semantic views (or a short list of marts). Never raw or staging data. No write privileges.
3. Agent SQL tools are read-only and have a query timeout.
4. Agent warehouses: XS, 60 s auto-suspend, short statement timeout, daily resource monitor that suspends immediately.
5. Tokens are role-restricted and expire; production uses OAuth or a network policy.
6. Every agent query is tagged and reviewed weekly (Lab 10).

## Prerequisites

- Lab 8 complete: `SV_REVENUE` built
- Claude Code installed (`npm install -g @anthropic-ai/claude-code`) and signed in
