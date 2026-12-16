# Student Lab 6: Warehouse Sizing and Guardrails

## What your instructor gave you

| Item | Value |
|---|---|
| Your warehouse | `QUICKLABS_<USER>_WH`, with MODIFY so you can resize it |
| Lab SQL | [sizing-and-guardrails.sql](sizing-and-guardrails.sql) |

## Resources you'll create yourself

None new. You resize your own warehouse and put it back.

---

## Part 1: Build the same model at three sizes

Every query dbt runs for a model is tagged `dbt:<model name>` (`macros/set_query_tag.sql`), which
is how Part 2 finds them.

```bash
cd dbt-project
dbt run --select +fct_order_lines --vars '{tpch_schema: TPCH_SF10}'     # build parents on SF10 once
```
Then for each size:
```sql
alter warehouse quicklabs_<USER>_wh set warehouse_size = xsmall;   -- then small, then medium
```
```bash
dbt run --select fct_order_lines --full-refresh --vars '{tpch_schema: TPCH_SF10}'
```

---

## Part 2: Price each run

Run Part 1 of [sizing-and-guardrails.sql](sizing-and-guardrails.sql) and fill in:

| Size | Seconds | Credits per hour | Estimated credits | Faster than XS by |
|---|---|---|---|---|
| XS | | 1 | | 1x |
| S | | 2 | | |
| M | | 4 | | |

Apply the sizing rule: keep a bigger size only if it ran at least about twice as fast as the size below it.
Which size wins for this model? Put the warehouse back to XS (the next line in the SQL file).

---

## Part 3: Route one model to its own warehouse

You only have one build warehouse, so this part is a dry run. In `fct_order_lines.sql`, add to the config block:
```sql
        snowflake_warehouse='quicklabs_<USER>_wh',
```
```bash
dbt run --select fct_order_lines --vars '{tpch_schema: TPCH_SF10}'
```
In **Monitoring → Query History**, filter on your user: dbt switched to that warehouse with a
`use warehouse` statement before the model and switched back after it. In a real project this
points at `transform_l_wh` while every other model stays on XS. Remove the line afterwards.

---

## Part 4: Trigger a timeout

Run Part 3 of the SQL. The `generator` query is stopped after 10 seconds with
`Statement reached its statement or warehouse timeout`. That is what protects you from a
runaway model or an agent query.

---

## Part 5: Read your guardrails

Run Parts 4 and 5 of the SQL and fill in:

| Item | Value |
|---|---|
| Build warehouse monitor: used / quota credits | |
| Agent warehouse statement timeout | |
| Credits used by your warehouses in the last 7 days | |

> **Ask AI**
> ```
> We run dbt on Snowflake. Nightly build: 400 models, 45 minutes on a Medium warehouse.
> Five models take 30 of those minutes. Using per-second billing and the 60-second minimum,
> lay out the options (resize, per-model warehouse, incremental, multi-cluster) and the
> cost trade-off of each.
> ```

---

## Assignment: write your warehouse standard

Take [warehouse-standard.sql](warehouse-standard.sql) and adapt it for a company you know: which
workloads, which sizes, which quotas. Write one sentence per warehouse explaining the size.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `Insufficient privileges to operate on warehouse` when resizing | Missing MODIFY grant | Ask the instructor to rerun your setup block |
| Part 2 query returns nothing | Runs not tagged, or the tag differs | Check `macros/set_query_tag.sql` exists; look at `query_tag` in Query History |
| Medium run not faster than Small | Model is too small to use the extra compute | That is the finding: stay on the smaller size |
| Warehouse suspended mid-run | Daily 10-credit resource monitor | Guardrail working; ask the instructor |
