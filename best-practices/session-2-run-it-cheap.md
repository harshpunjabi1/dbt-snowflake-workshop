# Session 2: Run It Cheap

Level 2, Cost-controlled: every credit is attributable to a model, user or idle time; hard limits
stop runaway spend; and the team reviews cost every week.

## 1. Query performance

| # | Standard | How to check |
|---|---|---|
| 1.1 | The query profile is read before any warehouse is resized | Pull request notes |
| 1.2 | Filters on raw columns with ranges; filter columns never wrapped in functions | SQL review |
| 1.3 | Filters applied as early as possible, inside import CTEs | SQL review |
| 1.4 | Large models scan a small share of partitions for their filters | `partitions_scanned / partitions_total` in query history |
| 1.5 | No remote spilling on scheduled jobs | `bytes_spilled_to_remote_storage` |
| 1.6 | No joins that multiply rows unintentionally | Key tests; join node rows in profile |
| 1.7 | No `order by` in models unless a consumer needs it; `union all` by default | SQL review |
| 1.8 | Clustering keys, search optimization, query acceleration and materialized views only after measuring, each with its serverless cost tracked | `SYSTEM$CLUSTERING_INFORMATION`; metering by service |

## 2. Warehouses

| # | Standard | How to check |
|---|---|---|
| 2.1 | One warehouse per workload: load, transform, BI, AI, dev | `show warehouses` |
| 2.2 | Every warehouse starts at XS and is resized only with a measured before and after (bigger size kept only if about 2x faster) | Change log |
| 2.3 | Heavy models get a bigger warehouse through `snowflake_warehouse`; the project default stays small | Model configs |
| 2.4 | Concurrency is solved with multi-cluster (scale out), slow queries with size (scale up) | Warehouse settings vs queueing |
| 2.5 | `AUTO_SUSPEND = 60` for build, load, AI and dev warehouses; BI longer only if it pays for itself in cache hits | `show warehouses` |
| 2.6 | dbt `threads` matched to what the warehouse can run without queueing | `queued_overload_time` |

## 3. Guardrails

| # | Standard | How to check |
|---|---|---|
| 3.1 | Statement timeout on every warehouse (and an account-level ceiling) | `show parameters like 'statement_timeout%' in warehouse` |
| 3.2 | Queued timeout on every warehouse | `show parameters` |
| 3.3 | Resource monitor on every warehouse: notify, suspend, suspend immediately | `show resource monitors` |
| 3.4 | Account budget with alerts; custom budgets for serverless and AI spend | Snowsight budgets |

## 4. Cost attribution

| # | Standard | How to check |
|---|---|---|
| 4.1 | Every dbt query tagged with its model | `query_tag` in query history |
| 4.2 | Every tool and agent has its own user and query tag | `show users`; query history |
| 4.3 | Cost per dbt model reported from `QUERY_ATTRIBUTION_HISTORY` | Saved query or dashboard |
| 4.4 | Cost per user and per warehouse reported | Saved query or dashboard |
| 4.5 | Idle share per warehouse measured (billed minus attributed) | Saved query |
| 4.6 | Spend baseline by service type (compute, serverless, cloud services, AI, storage) known | `METERING_DAILY_HISTORY` |

## 5. Build efficiency

| # | Standard | How to check |
|---|---|---|
| 5.1 | Every model in the top 10 by cost is incremental or has a written reason not to be | Cost report vs materialization |
| 5.2 | Incremental merges limited with `incremental_predicates` where they help (measured) | Model config; before and after |
| 5.3 | Production builds skip unchanged sources (`source_status:fresher+`) where sources are loaded on a schedule | Job definition |
| 5.4 | Marts with no reads in 90 days deprecated, then deleted | `ACCESS_HISTORY` |
| 5.5 | Full refreshes scheduled and counted | Job definitions; query history |

## 6. Storage

| # | Standard | How to check |
|---|---|---|
| 6.1 | Rebuildable data is transient (no Fail-safe) | `TABLE_STORAGE_METRICS` |
| 6.2 | Time Travel retention set per schema: 1 day or less for rebuildable schemas, longer only for data you cannot reload | `show schemas`: `retention_time` |
| 6.3 | Dev and CI schemas older than 30 days dropped | `information_schema.schemata.last_altered` |
| 6.4 | Clones and old snapshots reviewed for storage they hold | `TABLE_STORAGE_METRICS` |

## 7. Weekly cost review

| # | Standard | How to check |
|---|---|---|
| 7.1 | One named owner, 30 minutes, every week | Calendar |
| 7.2 | Same five checks: total by service vs last week, top 10 models, idle share, remote spill, AI spend | Saved queries |
| 7.3 | Thresholds set (e.g. +20% week on week, 30% idle) and each breach gets an action and an owner | Review log |
| 7.4 | Results kept in one shared sheet or dashboard so trends are visible | Review log |
