# Analytics Engineering on dbt + Snowflake: Hands-On Labs

A hands-on workshop for teams that build analytics on **dbt** and **Snowflake**: how to build a
project that holds up in production, how to keep its Snowflake bill under control, and how to
make it safe for AI agents such as **Claude** to query through **MCP** (Model Context Protocol).

Cost is the thread through all three sessions: every design choice is tied back to credits.

Designed for **analytics engineers, data engineers and BI developers** who already write SQL and
want production-grade dbt + Snowflake practice, through instructor-led labs on real Snowflake
objects: not slides.

---

## Before you start

**Your instructor will provide:**
- Snowflake account URL, username and a temporary password (you set your own at first login)
- Your username slug (`<USER>`): everything before the `@` in your email, with dots replaced by underscores

**Naming rule: read this once, apply it everywhere:**

| Object | Name |
|---|---|
| Your role | `QUICKLABS_<USER>_ROLE` |
| Your warehouse | `QUICKLABS_<USER>_WH` (XS, 10 credits a day cap) |
| Your database | `QUICKLABS_<USER>_DB` (you own it; dbt builds every schema inside it) |
| Your agent role, warehouse and user (Labs 9, 10) | `QUICKLABS_<USER>_AGENT_ROLE`, `QUICKLABS_<USER>_AGENT_WH`, `QUICKLABS_<USER>_AGENT` |

Your role can only create objects inside your own database. A typo produces
`Insufficient privileges` or `does not exist` errors.

**Local tools you need:**
- Python 3.10 to 3.13 and `git`
- `openssl` (key-pair login for dbt, Lab 1)
- A GitHub account (Lab 4)
- PyCharm or VS Code (Lab 3)
- Claude Code (Lab 9): `npm install -g @anthropic-ai/claude-code`

---

## Workshop agenda

Three half-day sessions. Each session ends with a scorecard from [`best-practices/`](best-practices/).

| Session | Outcome | Labs |
|---|---|---|
| **1. Build it right** | A dbt project with enforced standards: layered models, linting, tests and CI that blocks a bad pull request | 1, 2, 3, 4 |
| **2. Run it cheap** | Credits per dbt model known, guardrails live, first savings measured | 5, 6, 7 |
| **3. Make it AI-ready** | Claude querying Snowflake through MCP with a governed semantic layer, hard limits and accuracy tests in CI | 8, 9, 10 |

---

## Workshop labs

| Lab | What it covers | Lab guide |
|---|---|---|
| Lab 1 | **Snowflake for analytics engineers**: architecture, micro-partitions, table types, warehouse sizes and billing, roles, key-pair login for dbt | [student-lab-1.md](lab-1-snowflake-for-analytics-engineers/student-lab-1.md) |
| Lab 2 | **Model design and materializations**: layers, grain, keys, naming, star schema, snapshots, how each materialization maps to a Snowflake object, incremental models | [student-lab-2.md](lab-2-model-design-and-materializations/student-lab-2.md) |
| Lab 3 | **Code quality and testing**: SQL style, SQLFluff, pre-commit, dbt-checkpoint, IDE setup with Jinja checks, unit tests, data tests, contracts, singular tests | [student-lab-3.md](lab-3-code-quality-and-testing/student-lab-3.md) |
| Lab 4 | **CI/CD**: GitHub Actions slim CI with state and defer, deploy only from main, PR schemas, zero-copy clone, PR template and CODEOWNERS | [student-lab-4.md](lab-4-ci-cd/student-lab-4.md) |
| Lab 5 | **Query performance**: query profile, pruning, spilling, exploding joins, caches, clustering | [student-lab-5.md](lab-5-query-performance/student-lab-5.md) |
| Lab 6 | **Warehouse sizing and guardrails**: a sizing method, per-model warehouses, auto-suspend, timeouts, resource monitors, budgets | [student-lab-6.md](lab-6-warehouse-sizing-and-guardrails/student-lab-6.md) |
| Lab 7 | **Cost attribution and cheaper builds**: query tags, cost per dbt model, full refresh vs incremental credits, storage and dead models | [student-lab-7.md](lab-7-cost-attribution-and-cheaper-builds/student-lab-7.md) |
| Lab 8 | **Semantic layer**: Snowflake semantic views built by dbt, descriptions as agent context, Cortex Analyst, eval tests | [student-lab-8.md](lab-8-semantic-layer/student-lab-8.md) |
| Lab 9 | **Agent guardrails and MCP**: agent identity, read-only Snowflake-managed MCP server, timeouts and spend caps, connecting Claude | [student-lab-9.md](lab-9-agent-guardrails-mcp/student-lab-9.md) |
| Lab 10 | **Skill files, evals and AI cost monitoring**: skill and rules files, golden questions, agent cost across warehouse, Cortex and LLM tokens | [student-lab-10.md](lab-10-skill-files-and-evals/student-lab-10.md) |

Labs build on each other in order. Lab 1 Part 5 (dbt connection) must work before Lab 2.

---

## Repository layout

| Path | What it is |
|---|---|
| [`dbt-project/`](dbt-project/) | The dbt project every lab works in. Copy it into your own GitHub repository in Lab 4. |
| [`setup/`](setup/) | Instructor scripts: shared roles, per-student role, warehouses, database, resource monitors, users, teardown |
| [`best-practices/`](best-practices/) | The standards checklist for each session. Use it to score your own project after the workshop. |
| `lab-*/` | One folder per lab: `README.md` (concepts and standards) and `student-lab-N.md` (step-by-step guide), plus SQL used in the lab |

---

## Dataset

| Data | Used in | How to get it |
|---|---|---|
| TPC-H (`SNOWFLAKE_SAMPLE_DATA.TPCH_SF1`, `TPCH_SF10`) | All labs | Already in every Snowflake account. Nothing to download or load. |

---

## Getting help

- Each lab guide ends with a **Troubleshooting reference** table: check there first.
- `Insufficient privileges` almost always means the wrong role is active: run `use role quicklabs_<USER>_role;`.
- Ask your instructor if you are stuck for more than a few minutes; don't lose session time.
