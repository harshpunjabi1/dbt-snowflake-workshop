# Lab 6: Warehouse Sizing and Guardrails

Warehouse compute is usually most of a Snowflake bill. This lab gives a repeatable method for
choosing a size, shows how to route only heavy dbt models to bigger compute, and sets the hard
limits that stop a bad query or a runaway job from burning credits.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-6.md](student-lab-6.md) | Build the same model at three sizes and price each run, route one model to its own warehouse, trigger a timeout, read your resource monitor |
| [sizing-and-guardrails.sql](sizing-and-guardrails.sql) | All SQL for the lab |
| [warehouse-standard.sql](warehouse-standard.sql) | Reference setup for a real account: one warehouse per workload with timeouts and monitors |

## What students will learn

- One warehouse per workload, and why
- A sizing method based on measurements, not guesses
- Scaling up (bigger size) vs scaling out (multi-cluster)
- Per-model warehouses in dbt with `snowflake_warehouse`
- Auto-suspend, statement timeouts, queued timeouts, resource monitors and budgets

## One warehouse per workload

| Warehouse | Used by | Starting size | Auto-suspend | Statement timeout |
|---|---|---|---|---|
| `LOAD_WH` | Ingestion tools | XS | 60 s | 1 hour |
| `TRANSFORM_WH` | dbt prod and CI | XS, size up with evidence | 60 s | 1 hour |
| `TRANSFORM_L_WH` | Only the dbt models that need it | L | 60 s | 1 hour |
| `BI_WH` | Dashboards | S, multi-cluster for concurrency | 300 to 600 s, to keep the cache warm | 15 minutes |
| `AI_WH` | AI agents (Lab 9) | XS | 60 s | 2 minutes |
| `DEV_WH` | Developers | XS | 60 s | 15 minutes |

Separate warehouses mean separate cost lines, separate limits, and one workload can never slow another.

## Sizing method

1. Start at XS.
2. Run the workload and open the query profile of its slowest query.
3. **Remote spilling** or a missed deadline: try one size up.
4. Keep the larger size only if the run got at least about twice as fast. Each size up doubles the
   credits per hour, so anything less costs more.
5. If only a few models need it, size up **those models only** with `snowflake_warehouse`, not the whole project.
6. Many users waiting (queueing), not slow queries: scale **out** with multi-cluster, not up.

Cost of one run = credits per hour for the size × seconds running ÷ 3600, with a minimum of 60 seconds each time the warehouse resumes.

### Per-model warehouse in dbt
```sql
{{ config(materialized='incremental', snowflake_warehouse='transform_l_wh') }}
```
or for a folder in `dbt_project.yml`:
```yaml
models:
  analytics:
    marts:
      finance:
        +snowflake_warehouse: transform_l_wh
```

## Guardrails

| Guardrail | Stops | Set with |
|---|---|---|
| Auto-suspend | Paying for an idle warehouse | `auto_suspend = 60` |
| Statement timeout | One runaway query | `statement_timeout_in_seconds` on the warehouse, user or account |
| Queued timeout | Jobs waiting forever on a busy warehouse | `statement_queued_timeout_in_seconds` |
| Resource monitor | A warehouse burning through a credit quota | `create resource monitor ... triggers on 100 percent do suspend` |
| Budget | Monthly overspend, including serverless and AI features | Snowsight **Admin → Cost Management → Budgets** (account budget and custom budgets) |
| Multi-cluster max | Scale-out running away | `max_cluster_count` |

Resource monitors cover warehouses only. Serverless features (automatic clustering, search
optimization, Cortex) need budgets.

## Standards from this lab

1. One warehouse per workload; every warehouse named for its workload.
2. Every warehouse: auto-suspend set, statement timeout set, queued timeout set, resource monitor attached.
3. Sizes change only with a measured before and after.
4. Large models get their own warehouse through `snowflake_warehouse`; the project default stays small.
5. An account budget with alerts exists; serverless and AI spend is in a custom budget.

## Prerequisites

- Lab 2 complete
