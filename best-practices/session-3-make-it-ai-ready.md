# Session 3: Make It AI-Ready

Level 3, AI-ready: AI agents such as Claude query Snowflake through governed metrics, under hard
cost and access limits, with their accuracy tested on every change and their cost known per answer.

## 1. Semantic layer

| # | Standard | How to check |
|---|---|---|
| 1.1 | Every business metric used by agents or BI is defined once, in a semantic layer (Snowflake semantic views or the dbt Semantic Layer) | Metric inventory vs semantic layer |
| 1.2 | The semantic layer is built by dbt from marts, versioned and deployed through CI | `models/semantic/` |
| 1.3 | Metrics, dimensions and tables have comments and synonyms for the words the business actually uses | `describe semantic view` |
| 1.4 | The top business questions have verified queries | Semantic view definition |
| 1.5 | Grants survive rebuilds (`copy_grants` or dbt grants) | `show grants on semantic view` after a deploy |

## 2. Agent access

| # | Standard | How to check |
|---|---|---|
| 2.1 | Every agent has its own service user, role and warehouse | `show users`, `show roles`, `show warehouses` |
| 2.2 | Agent roles read semantic views (or a short, named list of marts); never raw or staging data | `show grants to role <agent role>` |
| 2.3 | Agent roles have no write, create or ownership privileges | `show grants to role` |
| 2.4 | Agent SQL tools are read-only (`read_only: true` on Snowflake's MCP server SQL tool) | MCP server specification |
| 2.5 | PII the agent could reach is masked or excluded from its views | Masking policies; semantic view columns |
| 2.6 | Production agents authenticate with OAuth, or role-restricted expiring tokens behind a network policy | Security integration; `show user programmatic access tokens` |
| 2.7 | An inventory lists every MCP server and agent tool, with an owner | Inventory document |

## 3. Agent limits

| # | Standard | How to check |
|---|---|---|
| 3.1 | Agent warehouse: XS, 60 s auto-suspend | `show warehouses` |
| 3.2 | Short statement timeout on the agent warehouse (about 2 minutes) and a query timeout on the MCP SQL tool | `show parameters`; MCP specification |
| 3.3 | Daily resource monitor on the agent warehouse that suspends immediately | `show resource monitors` |
| 3.4 | Row limits and aggregate-only answers enforced in the skill file and by the semantic view | Skill file; golden questions 7 |
| 3.5 | Budget covering Cortex and other AI services | Snowsight budgets |

## 4. Agent context: skill and prompt files

| # | Standard | How to check |
|---|---|---|
| 4.1 | Every production agent has a skill (prompt) file in the repository | `.claude/skills/` or equivalent |
| 4.2 | It states: tool order, definitions of business terms, row limit, aggregate only, when to refuse, to state metric and filters, to stop on timeouts | Skill file review |
| 4.3 | Skill files change only through pull requests | Git history |

## 5. Accuracy

| # | Standard | How to check |
|---|---|---|
| 5.1 | Eval tests compare semantic-layer answers with direct mart answers for the top questions, in CI | `tests/evals/` |
| 5.2 | A golden-question set (10 to 50) with expected behaviour, including questions the agent must refuse | Golden questions file |
| 5.3 | Golden questions run before every agent or semantic layer change; at least 90% pass, zero numeric answers to must-refuse questions | Results log |
| 5.4 | Results logged with the change that triggered the run | Results log |

## 6. AI cost and audit

| # | Standard | How to check |
|---|---|---|
| 6.1 | Agent queries carry a query tag and are reviewable by user | Query history |
| 6.2 | Agent warehouse credits, Cortex service credits and LLM token spend tracked together | Saved queries + provider console |
| 6.3 | Cost per answer tracked weekly | Weekly review |
| 6.4 | Agent's most expensive and largest-result queries reviewed weekly | Saved query |

## 7. Coding agents in the dbt repository

| # | Standard | How to check |
|---|---|---|
| 7.1 | A rules file (`CLAUDE.md` or equivalent) states the project conventions for coding agents | Repository root |
| 7.2 | Coding agents use dev credentials only; prod keys never exist in their environment | Developer setup |
| 7.3 | AI-written changes go through the same pre-commit, CI and CODEOWNERS review | Branch rules |
