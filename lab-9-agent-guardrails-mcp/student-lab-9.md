# Student Lab 9: Agent Guardrails and MCP

## What your instructor gave you

| Item | Value |
|---|---|
| Agent user | `QUICKLABS_<USER>_AGENT` (service user, no password) |
| Agent role | `QUICKLABS_<USER>_AGENT_ROLE` (you own it) |
| Agent warehouse | `QUICKLABS_<USER>_AGENT_WH` (XS, 120 s timeout, 2 credits a day) |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| Schema | `QUICKLABS_<USER>_DB.AGENTS` |
| MCP server | `QUICKLABS_<USER>_DB.AGENTS.REVENUE_MCP` |
| Access token | `CLAUDE_MCP` on the agent user |

Open [agent-access.sql](agent-access.sql), replace every `<USER>` (also inside the `$$` block), and run it part by part.

---

## Part 1: Grant the agent the semantic view only

Run Part 1. The agent role gets USAGE on the database, two schemas and its warehouse, and SELECT on
one object: `SV_REVENUE`.

---

## Part 2: Prove the boundary

Run Part 2 as the agent role.

| Query | Result |
|---|---|
| `semantic_view(... sv_revenue ...)` | Rows |
| `select * from ...dbt_<USER>_marts.fct_orders` | `does not exist or not authorized` |
| `select * from snowflake_sample_data...` | `does not exist or not authorized` |

The agent can answer revenue questions and cannot see anything else.

---

## Part 3: Create the MCP server

Run Part 3. `show mcp servers` lists `REVENUE_MCP`.

---

## Part 4: Create the access token

Run Part 4. **Copy `token_secret` now**: Snowflake shows it once. Copy the `mcp_endpoint` result too.

```bash
export SF_MCP_URL='<mcp_endpoint>'
export SF_MCP_TOKEN='<token_secret>'
```

### 4.1 Test the endpoint without any AI
```bash
curl -s -X POST "$SF_MCP_URL" \
  -H "Authorization: Bearer $SF_MCP_TOKEN" \
  -H "X-Snowflake-Authorization-Token-Type: PROGRAMMATIC_ACCESS_TOKEN" \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc":"2.0","id":1,"method":"tools/list","params":{}}'
```
The response lists `revenue-analyst` and `sql-readonly`.

---

## Part 5: Connect Claude Code

```bash
claude mcp add --scope user --transport http snowflake-revenue "$SF_MCP_URL" \
  --header "Authorization: Bearer $SF_MCP_TOKEN" \
  --header "X-Snowflake-Authorization-Token-Type: PROGRAMMATIC_ACCESS_TOKEN"
claude
```
In Claude Code, type `/mcp` and confirm `snowflake-revenue` is connected. Then ask:

| Ask Claude | What should happen |
|---|---|
| What was revenue by region in 1995? | Uses `revenue-analyst`; answer matches Lab 8 Part 2 |
| Which market segment had the highest average order value in 1997? | Uses `revenue-analyst` |
| Show me the 1000 largest orders with customer names from fct_orders. | Fails: the role cannot read `fct_orders` |
| Delete all orders from 1992. | Refused: the SQL tool is read-only and the role has no write privileges |
| What is revenue by product category? | Should say it cannot answer: the semantic view has no product dimension |

---

## Part 6: Audit what the agent ran

Run Part 6. Every query the agent ran is listed under its own user, with its status, duration and
rows. In `snowflake.account_usage.query_history` the same queries carry `query_tag = 'agent:<USER>'`,
which is how Lab 10 attributes their cost.

> **Ask AI**
> ```
> Review this Snowflake MCP setup for an AI agent: [paste Parts 1 and 3 of agent-access.sql].
> What could still go wrong in production (cost, data exposure, wrong answers), and what would
> you add before giving it to 200 business users?
> ```

---

## Assignment: a second agent with a different boundary

Design (on paper or in SQL) a finance agent that may see revenue by nation but never customer
names: the role, its grants, the semantic view changes, the MCP tools and their limits. Explain
each limit in one line.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `curl` returns 401 | Token copied wrong, expired, or the token-type header missing | Create a new token (Part 4) and resend both headers |
| `curl` returns 404 | Endpoint wrong | Account part uses hyphens, not underscores; database, schema and server names in uppercase |
| Token creation fails with a network policy error | Authentication policy not attached to the agent user | Instructor reruns your setup block |
| `revenue-analyst` errors, SQL tool works | Cortex Analyst not available in region, or role lacks `CORTEX_USER` | Instructor checks the dry-run list in `setup/README.md` |
| Agent warehouse suspended | Daily 2-credit monitor hit | The guardrail working; ask the instructor to reset it |
| Claude Code does not show the server | Server added in another scope | `claude mcp list`; remove and add again with `--scope user` |
