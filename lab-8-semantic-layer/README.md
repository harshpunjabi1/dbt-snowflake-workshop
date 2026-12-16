# Lab 8: Semantic Layer

An AI agent that writes its own joins will eventually join at the wrong grain or pick the wrong
column, and answer confidently. A semantic layer defines each metric and relationship once, so the
agent asks for "net revenue by region" and Snowflake writes the SQL. This lab builds one with dbt.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-8.md](student-lab-8.md) | Build the semantic view through dbt, query it, ask Cortex Analyst a question, break a metric and watch the eval test catch it |

## What students will learn

- Snowflake semantic views: logical tables, relationships, facts, dimensions, metrics, synonyms
- Building and versioning a semantic view as a dbt model (`dbt_semantic_view` package)
- dbt descriptions as context for agents (`persist_docs`)
- Querying with `semantic_view()` and with Cortex Analyst
- Eval tests: the semantic layer's answer must equal the marts' answer, checked in CI

## Choosing a semantic layer

| Option | Best when | Notes |
|---|---|---|
| **Snowflake semantic view** (used here) | Agents use Cortex Analyst, Cortex Agents or Snowflake's managed MCP server | A database object with its own grants. Holds synonyms, comments and verified queries. Queryable from any SQL client. |
| **dbt Semantic Layer** (MetricFlow) | Metrics must serve several warehouses or BI tools through dbt | Serving metrics through its APIs requires the dbt platform |

Whichever you choose: one definition per metric, kept in the dbt repository, changed only through a pull request.

## The semantic view in this project

[`dbt-project/models/semantic/sv_revenue.sql`](../dbt-project/models/semantic/sv_revenue.sql)

| Part | What it defines |
|---|---|
| `tables` | `orders` (`fct_orders`) and `customers` (`dim_customers`), with primary keys and synonyms |
| `relationships` | `orders.customer_id` references `customers` |
| `facts` | `net_amount`: row-level value used by metrics |
| `dimensions` | `ordered_date`, `order_year`, `region`, `nation`, `market_segment` with synonyms such as "territory" |
| `metrics` | `net_revenue` (the default meaning of "revenue"), `order_count`, `average_order_value` |

Because the view references `ref('fct_orders')`, dbt builds it after the marts and lineage shows
which dashboards and agents depend on which models (`exposures` in `_core__exposures.yml`).

## Context for agents

1. Every mart and mart column has a description that says grain, units, currency and filters.
2. `persist_docs` writes them into Snowflake comments, where Cortex Analyst and MCP clients read them.
3. The semantic view adds synonyms ("sales", "territory") so plain questions map to the right field.
4. Verified queries (`AI_VERIFIED_QUERIES` clause) give the agent known-good SQL for the top business questions.

## Eval tests

`dbt-project/tests/evals/` holds one test per golden question. Each asks the question through the
semantic view and directly from the marts, and fails if the answers differ. They run in CI on every
pull request, so a metric change that alters an answer cannot merge unnoticed.

## Standards from this lab

1. Every business metric agents or BI tools use is defined once, in the semantic layer.
2. The semantic view is a dbt model: versioned, reviewed, deployed by CI.
3. Every mart column an agent can reach has a description; descriptions are persisted to Snowflake.
4. The top business questions have eval tests and verified queries.

## Prerequisites

- Lab 2 complete (marts built)
- Cortex Analyst available in the account's region (instructor checks in the dry run)
