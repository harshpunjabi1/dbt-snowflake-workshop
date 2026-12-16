# Lab 10: Skill Files, Evals and AI Cost Monitoring

Guardrails (Lab 9) stop the worst outcomes. This lab makes the agent good and keeps it that way:
a skill file that tells it how to answer, golden questions that prove it still does after every
change, and cost monitoring that puts a price on each answer. It also covers the other side of AI
in analytics engineering: coding agents working in the dbt repository.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-10.md](student-lab-10.md) | Ask the golden questions without and with the skill file, compare, then measure what the agent cost |
| [golden-questions.md](golden-questions.md) | The ten golden questions, expected behaviour and pass rule |
| [ai-cost-monitoring.sql](ai-cost-monitoring.sql) | Agent warehouse credits, Cortex Analyst credits, most expensive agent queries, cost per answer |
| [`dbt-project/.claude/skills/snowflake-revenue/SKILL.md`](../dbt-project/.claude/skills/snowflake-revenue/SKILL.md) | Skill file for the revenue agent |
| [`dbt-project/CLAUDE.md`](../dbt-project/CLAUDE.md) | Rules file for coding agents in the repository |

## What students will learn

- What goes in a skill file (prompt file) and why: tool order, definitions, row limits, when to refuse
- Golden questions: deterministic eval tests in CI plus a behavioural check of the agent
- The three parts of an agent's bill: Snowflake warehouse, Cortex services, LLM tokens
- Cost per answer as the number to watch
- Rules files and dev-only credentials for coding agents in the dbt repo

## Skill file: what it must say

| Section | Why |
|---|---|
| Which tool first, and when to fall back | Stops the agent writing SQL when a governed metric exists |
| Definitions of each business term | "Revenue" means one thing, every time |
| Aggregate only, at most N rows | Large results are paid twice: warehouse time and LLM tokens |
| When to refuse | A confident wrong answer is worse than "I can't answer that" |
| State metric and filters under every answer | Lets a human check the answer in seconds |
| Stop on timeout or suspended warehouse | Prevents retry loops that burn credits |

Skill files live in the repository and change through pull requests, like models.

## The agent's bill

| Part | Paid to | Seen in |
|---|---|---|
| Warehouse queries the agent runs | Snowflake | `WAREHOUSE_METERING_HISTORY` for the agent warehouse; `QUERY_ATTRIBUTION_HISTORY` by query tag |
| Cortex Analyst messages | Snowflake | `CORTEX_ANALYST_USAGE_HISTORY` |
| The LLM reading tool results and writing answers | The model provider (for Claude, Anthropic) | Provider's usage console |

**Cost per answer** = (warehouse + Cortex + LLM) ÷ questions answered. Track it weekly; a jump means
the agent is pulling more data or retrying.

## Coding agents in the dbt repo

| Rule | Where |
|---|---|
| Project conventions written down for the agent | `CLAUDE.md` (Claude Code), or the equivalent rules file for other tools |
| Dev credentials only; never `ci` or `prod` targets | `CLAUDE.md`, and the agent's environment never has prod keys |
| Same checks as humans: parse, lint, build, tests | Pre-commit and CI do not care who wrote the code |
| Same review: CODEOWNERS approval on every pull request | Branch protection |

## Standards from this lab

1. Every production agent has a skill file in the repository: tool order, definitions, row limit, refusal rules.
2. Golden questions: eval tests in CI for the numbers, and a behavioural run before every agent change (90% pass, zero wrong answers on "should refuse" questions).
3. Agent cost per answer is tracked weekly across warehouse, Cortex and LLM tokens.
4. Coding agents follow a rules file, use dev credentials only, and go through the same CI and review as people.

## Prerequisites

- Lab 9 complete: Claude Code connected to your MCP server
