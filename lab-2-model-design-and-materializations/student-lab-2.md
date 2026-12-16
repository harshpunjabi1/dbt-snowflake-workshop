# Student Lab 2: Model Design and Materializations

## What your instructor gave you

| Item | Value |
|---|---|
| dbt project | `dbt-project/` in this repository |
| Connection | Working from Lab 1 (`dbt debug` passes) |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| Staging views | `QUICKLABS_<USER>_DB.DBT_<USER>_STAGING.*` |
| Marts | `QUICKLABS_<USER>_DB.DBT_<USER>_MARTS.*` |
| Snapshot | `QUICKLABS_<USER>_DB.DBT_<USER>_SNAPSHOTS.CUSTOMERS_SNAPSHOT` |

---

## Part 1: Walk the project

Open `dbt-project/` in your editor and find each of these. Answer the question next to it.

| File | Question |
|---|---|
| `dbt_project.yml` | Which layer is a view, which is a table? Where are grants set? |
| `macros/generate_schema_name.sql` | Why does your schema start with `dbt_<USER>_`? What happens in prod? |
| `models/staging/tpch/stg_tpch__lineitem.sql` | What does staging do to `l_extendedprice`? Why no joins here? |
| `models/intermediate/int_customers_with_geography.sql` | Why is this not a mart? |
| `models/marts/core/_core__models.yml` | What is the grain of each mart? Which columns are tested? |
| `models/marts/core/fct_order_lines.sql` | What runs only when `is_incremental()` is true? |

---

## Part 2: Install packages and build

```bash
dbt deps
dbt build --exclude path:models/semantic path:tests/evals
```
The semantic layer and its eval tests come in Lab 8.

`dbt build` runs each model and then its tests, in dependency order. A failed test stops
everything downstream of it.

---

## Part 3: See what dbt created in Snowflake

```sql
use role quicklabs_<USER>_role;
show views in schema quicklabs_<USER>_db.dbt_<USER>_staging;
show tables in schema quicklabs_<USER>_db.dbt_<USER>_marts;
```

| Check | Expected |
|---|---|
| Staging | 5 views |
| Marts `kind` column | `TRANSIENT` for all three |
| `int_customers_with_geography` | Not in Snowflake at all: it is ephemeral, compiled into `dim_customers` |

Open `target/compiled/analytics/models/marts/core/dim_customers.sql` and find the intermediate
model inlined as a CTE.

---

## Part 4: Run the incremental model twice

### 4.1 Second run
```bash
dbt run --select fct_order_lines
```

### 4.2 Find the MERGE
```sql
select query_text, rows_inserted, rows_updated, total_elapsed_time / 1000 as seconds
from table(quicklabs_<USER>_db.information_schema.query_history_by_user(result_limit => 50))
where query_text ilike 'merge into%fct_order_lines%'
order by start_time desc
limit 1;
```
The first build created the table. This run merged only the lookback window: rows shipped in the
last 3 days of data (`var('lookback_days')`) were updated, nothing else was touched.

### 4.3 Change the lookback
```bash
dbt run --select fct_order_lines --vars '{lookback_days: 30}'
```
Rerun the query in 4.2. More rows updated, more seconds. That is the trade-off you tune.

---

## Part 5: Take a snapshot

```bash
dbt snapshot
```
```sql
select customer_id, market_segment, dbt_valid_from, dbt_valid_to
from quicklabs_<USER>_db.dbt_<USER>_snapshots.customers_snapshot
limit 10;
show tables like 'CUSTOMERS_SNAPSHOT' in schema quicklabs_<USER>_db.dbt_<USER>_snapshots;
```
`kind` is `TABLE`, not `TRANSIENT`: `dbt_project.yml` sets `+transient: false` for snapshots,
because history cannot be rebuilt.

> **Ask AI**
> ```
> Here is my dbt project's layer layout: staging views, ephemeral intermediate models,
> table and incremental marts, permanent snapshots. Review it as a senior analytics engineer:
> what would you change for a 500-model project on Snowflake, and why?
> ```

---

## Assignment: add a dimension

Add `dim_parts` from `SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.PART`: a source entry, `stg_tpch__parts`,
the mart, its YAML with grain, descriptions and key tests, and a `relationships` test from
`fct_order_lines.part_id`. Build it with `dbt build --select +dim_parts+`.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `dbt deps` fails | No internet to hub.getdbt.com | Retry on another network, or ask the instructor for a packages bundle |
| `Object 'SNOWFLAKE_SAMPLE_DATA.TPCH_SF1.ORDERS' does not exist` | Role lacks the sample data grant | Instructor reruns `setup/01_admin_setup.sql` |
| Grant error on marts: role `QUICKLABS_REPORTER` does not exist | Admin setup not run | Instructor reruns setup, or `export DBT_REPORTER_ROLE=quicklabs_<USER>_role` |
| Models build into `PUBLIC` | `DBT_SCHEMA` not exported | `export DBT_SCHEMA=dbt_<USER>` |
| `relationships` test fails on `fct_order_lines` | Marts built out of order after a partial run | `dbt build --select +fct_order_lines+` |
