# Student Lab 5: Query Performance

## What your instructor gave you

| Item | Value |
|---|---|
| Lab SQL | [performance-lab.sql](performance-lab.sql) |
| Problem finder | [find-problem-queries.sql](find-problem-queries.sql) |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| Schema | `QUICKLABS_<USER>_DB.LAB5` |
| Tables | `LINEITEM_BY_DATE`, `LINEITEM_RANDOM` (60 million rows each) |

Open [performance-lab.sql](performance-lab.sql) in a worksheet, replace `<USER>`, and run it block by
block. After each query, open **Query details → Query profile** and record the numbers below.

---

## Part 1: Build two copies of the same table

Run the two `create or replace transient table` statements. Same 60 million rows; one sorted by
ship date, one shuffled.

---

## Part 2: Same filter, two layouts

| Table | Partitions scanned | Partitions total | Seconds |
|---|---|---|---|
| `lineitem_by_date` | | | |
| `lineitem_random` | | | |

The sorted table skips almost everything. The shuffled one reads almost everything for the same
answer. Same warehouse, same query, very different cost.

**dbt takeaway:** large incremental models append in date order, so they stay well laid out for
date filters. A full rebuild with no `order by` on a huge table can lose that layout.

---

## Part 3: A function on the filter column

| Query | Partitions scanned |
|---|---|
| Range filter on `l_shipdate` (Part 2) | |
| `to_char(l_shipdate, 'YYYY-MM') = '1995-01'` | |

Write down whether pruning held. Snowflake can sometimes prune through simple functions, but you
cannot rely on it; a range on the raw column always prunes.

---

## Part 4: Clustering depth

Compare `average_depth` in the two `system$clustering_information` results. This is the number to
check before paying for a clustering key on a real table.

---

## Part 5: Exploding join

| Query | Rows into join | Rows out of join |
|---|---|---|
| Lines joined to lines | | |
| Lines joined to orders | | |

The first multiplies rows because both sides have many rows per `l_orderkey`. In a dbt model this
shows up as inflated revenue and a slow build. The `relationships` and `unique` tests from Lab 3 are
what catch it before it ships.

---

## Part 6: Caches

| Step | What the profile shows |
|---|---|
| 6.1 second run | Query result reuse, 0 seconds of warehouse time |
| 6.2 `count(*)` | Answered from metadata |
| 6.3 before suspend | Percentage scanned from cache: |
| 6.3 after suspend | Percentage scanned from cache: |

> **Ask AI**
> ```
> Here is a Snowflake query profile summary: [paste the statistics panel of your slowest query].
> What is the bottleneck, what would you change in the SQL first, and when would a bigger
> warehouse actually be the right fix?
> ```

---

## Part 7: Find problem queries across the account

Run each query in [find-problem-queries.sql](find-problem-queries.sql). Your Lab 5 queries
appear in them (the views can lag by up to 45 minutes). These four queries are part of the weekly
cost review in Lab 7.

---

## Assignment: fix a slow model

Your dbt project now reads `TPCH_SF10` (`--vars '{tpch_schema: TPCH_SF10}'`). Build `fct_order_lines`
with a full refresh, open its query profile, and write three lines: the most expensive node, whether
it spilled, and one change to the SQL or config that would make it cheaper.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| Both tables scan the same partitions | Result cache answered, or the profile is from the wrong query | Confirm `use_cached_result = false`, rerun, open the newest profile |
| `Statement reached its statement or warehouse timeout` | The CTAS took longer than your warehouse's 1800-second limit | Expected only on a very busy account; ask the instructor |
| Resource monitor suspended your warehouse | Daily 10-credit cap reached | Ask the instructor; this is the guardrail working |
| `find-problem-queries.sql` returns nothing | Account usage views lag | Wait and rerun, or check Query History in Snowsight |
