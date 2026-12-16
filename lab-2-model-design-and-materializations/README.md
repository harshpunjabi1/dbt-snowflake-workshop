# Lab 2: Model Design and Materializations

How to lay out a dbt project so anyone can find, trust and change a model, and how each
materialization turns into a Snowflake object with its own cost.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-2.md](student-lab-2.md) | Walk the project, build it, inspect what dbt created in Snowflake, run an incremental model twice, take a snapshot |

## What students will learn

- The four layers and the one job each layer does
- Grain, keys and naming rules that make a mart safe to join
- Star schemas and shared dimensions
- What each materialization creates in Snowflake, and when to use it
- How an incremental model merges, and why it needs a lookback window
- Snapshots for history (SCD Type 2)

## Layers

| Layer | Folder | Naming | Materialized as | Rules |
|---|---|---|---|---|
| Sources | `models/staging/<source>/_<source>__sources.yml` | as loaded | not built | Declared once with descriptions and freshness. Only staging reads them. |
| Staging | `models/staging/<source>/` | `stg_<source>__<table>` | view | One model per source table. Rename, cast, convert units. No joins, no aggregations. |
| Intermediate | `models/intermediate/` | `int_<entity>_<verb>` | ephemeral or view | Reusable joins and logic. Never exposed to BI tools or agents. |
| Marts | `models/marts/<domain>/` | `fct_<process>`, `dim_<entity>` | table or incremental | Wide, documented, tested. The only layer BI tools and agents read. |

In this project: 5 staging models on TPC-H, `int_customers_with_geography`, and three marts:
`dim_customers`, `fct_orders`, `fct_order_lines`.

## Grain, keys and naming

1. Every model's description states its grain: "one row per order line".
2. Every model has one primary key, tested `unique` and `not_null`.
3. Surrogate keys come from `dbt_utils.generate_surrogate_key`, with the natural key kept beside them.
4. Every foreign key in a fact has a `relationships` test to its dimension.
5. Shared dimensions (customer, product, date) are built once and joined everywhere.
6. Column names: booleans `is_`/`has_`, timestamps `_at`, dates `_date`, money with currency `_usd`,
   keys `<entity>_id`. The same column has the same name in every model.
7. No business logic in BI tools. If two dashboards compute the same number, it belongs in a mart or the semantic layer.
8. A model over about 200 lines, or joining more than five CTEs, is split into intermediate models.

## Materializations on Snowflake

| Materialization | Creates | Rebuild cost | Use when |
|---|---|---|---|
| `view` | View | None at build; paid on every read | Staging, light logic |
| `ephemeral` | Nothing (inlined as a CTE) | None | Small steps used by one or two models |
| `table` | Transient table, rebuilt in full | Full scan every run | Marts that rebuild in minutes |
| `incremental` | Transient table, merged | Only new and changed rows | Large facts and event tables |
| `dynamic_table` | Dynamic table | Snowflake refreshes to a target lag | Freshness-driven pipelines without a scheduler |
| `snapshot` | Permanent table | Compares and inserts changes | History you cannot rebuild |

### Incremental strategies on Snowflake

| Strategy | What dbt runs | Use when |
|---|---|---|
| `merge` (default) | `MERGE` on `unique_key` | Rows can be updated |
| `delete+insert` | Delete matching keys, then insert | Large batch replacements |
| `append` | `INSERT` only | Immutable events, no duplicates possible |
| `microbatch` | One query per time period (`event_time`, `batch_size`) | Large time series; reprocess a single day safely |

Rules for every incremental model:
1. Has a `unique_key` unless it is append-only.
2. Reprocesses a **lookback window** so late-arriving rows are not lost. `fct_order_lines` uses `var('lookback_days')`.
3. Sets `on_schema_change` deliberately (`append_new_columns` here).
4. Full refreshes are run on purpose, never by accident. Very large models set `full_refresh: false`.

## Standards from this lab

The checklist version is in [best-practices/session-1-build-it-right.md](../best-practices/session-1-build-it-right.md), sections 1 and 2.

## Prerequisites

- Lab 1 Part 5 complete: `dbt debug` passes
