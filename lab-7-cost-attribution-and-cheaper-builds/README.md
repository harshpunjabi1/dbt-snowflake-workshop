# Lab 7: Cost Attribution and Cheaper Builds

You cannot cut what you cannot see. This lab ties every credit to a dbt model, a user or a
warehouse's idle time, then makes the most expensive model cheaper and measures the saving.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-7.md](student-lab-7.md) | Baseline spend, cost per model, idle cost, convert a full rebuild to incremental and measure it, clean up storage, find dead marts |
| [cost-attribution.sql](cost-attribution.sql) | All SQL for the lab |
| [weekly-cost-review.sql](weekly-cost-review.sql) | Five checks a team runs every week |

## What students will learn

- How Snowflake bills: compute, serverless features, cloud services, storage, AI services, data transfer
- Query tags from dbt, and per-query cost from `QUERY_ATTRIBUTION_HISTORY`
- Cost per dbt model, per user and per warehouse, and idle cost
- The dbt changes that save the most: incremental models, transient tables, fewer full refreshes, deleting dead models
- Storage: Time Travel retention, transient schemas, stale dev and CI schemas
- A weekly cost review a team can actually keep up

## Where the bill comes from

| Bucket | Driven by | Seen in |
|---|---|---|
| Warehouse compute | Queries, plus idle time before auto-suspend | `WAREHOUSE_METERING_HISTORY` |
| Serverless | Automatic clustering, search optimization, materialized views, Snowpipe, tasks, dynamic table refreshes | `METERING_DAILY_HISTORY` by `service_type` |
| Cloud services | Compilation, metadata. Billed only above 10% of daily compute. | `METERING_DAILY_HISTORY` |
| AI services | Cortex Analyst, Cortex functions, agents | Cortex usage views (Lab 10) |
| Storage | Active data + Time Travel + Fail-safe | `TABLE_STORAGE_METRICS` |
| Data transfer | Moving data across regions or clouds | `DATA_TRANSFER_HISTORY` |

## Attribution

| Question | How |
|---|---|
| Which dbt model costs most? | dbt tags each model's queries (`macros/set_query_tag.sql` → `dbt:<model>`); group `QUERY_ATTRIBUTION_HISTORY.CREDITS_ATTRIBUTED_COMPUTE` by `QUERY_TAG` |
| Which user, tool or agent? | Group the same view by `USER_NAME`. Give every tool its own user (Lab 1). |
| How much is idle? | Warehouse credits billed minus credits attributed to queries |

`QUERY_ATTRIBUTION_HISTORY` leaves out idle time and very short queries, and lags by several hours.

## The savings that matter most, in order

1. **Turn the most expensive full rebuild into an incremental model.** Usually the single largest saving.
2. **Delete marts nobody reads.** Every one is a nightly build paid for nothing.
3. **Cut idle time.** Auto-suspend at 60 seconds for build warehouses; consolidate rarely used warehouses.
4. **Right-size** with the Lab 6 method, per model.
5. **Storage**: transient tables (dbt's default), 1 day Time Travel on rebuildable schemas, drop stale dev and CI schemas.
6. **Fewer full refreshes**: schedule them, never run them by habit.

## Standards from this lab

1. Every dbt query is tagged with its model; every other tool uses its own user and a query tag.
2. Cost per model, per user and idle share are reviewed weekly by a named owner.
3. Any model in the top 10 by cost has a written reason to stay a full rebuild.
4. Marts with no reads in 90 days are deprecated, then deleted.
5. Rebuildable schemas keep at most 1 day of Time Travel; dev and CI schemas older than 30 days are dropped.

## Prerequisites

- Lab 6 complete. Instructor ran Part 2 the day before (attribution lags).
