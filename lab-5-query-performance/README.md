# Lab 5: Query Performance

Most Snowflake cost comes from queries that read more data than they need. This lab teaches
how to read a query profile and fix the four problems behind most slow, expensive dbt models,
before anyone reaches for a bigger warehouse.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-5.md](student-lab-5.md) | Prove pruning with sorted vs unsorted copies of the same table, break pruning with a function, cause and spot an exploding join, use each cache, check clustering |
| [performance-lab.sql](performance-lab.sql) | All SQL for the lab |
| [find-problem-queries.sql](find-problem-queries.sql) | Account-wide queries that find spilling, poor pruning and exploding joins. Reused in the weekly cost review (Lab 7). |

## What students will learn

- How to read the query profile: most expensive node, partitions scanned, bytes spilled, rows in vs rows out
- Pruning, and the three things that stop it
- Spilling to local and remote storage, and what it means
- Exploding joins
- Result cache, warehouse cache and metadata answers
- When clustering keys, search optimization and query acceleration are worth paying for

## The query profile: what to look at

| Signal | Where | What it means |
|---|---|---|
| Most expensive node | Profile overview, % of time | Start every investigation here |
| Partitions scanned vs total | TableScan node | Close to total on a filtered query means pruning failed |
| Bytes spilled to local storage | Statistics | Memory ran out; slower, still acceptable |
| Bytes spilled to remote storage | Statistics | Memory and local disk ran out; much slower. Fix the query, or size up for that model only. |
| Join output rows much larger than inputs | Join node | Exploding join: joined at the wrong grain |
| Query result reuse | Overview | Answer came from the result cache; no warehouse time |

## Pruning

Snowflake keeps min/max values per column for every micro-partition. A filter lets it skip
partitions whose range cannot match. Pruning fails when:

1. **Data is not laid out by the filter column.** Rows for one month are spread across every partition.
   Fix: load or rebuild in the order you filter by (dates, usually), or add a clustering key on large tables.
2. **The filter column is wrapped in a function.** `where to_char(shipped_date, 'YYYY-MM') = '1995-01'` hides the
   raw value; filter on the raw column with a range instead.
3. **The filter is not known until runtime** in a way the optimizer cannot push down (for example
   comparing to a subquery). Check the profile; Snowflake can prune on some runtime filters, but not all.

## Rules for dbt models

1. Read the profile before changing the warehouse size.
2. Filter as early as possible, inside import CTEs.
3. Filter on raw columns with ranges; never wrap the filter column in a function.
4. Select only the columns you need from large tables (columnar storage reads only those columns).
5. Join at the right grain. A join that multiplies rows is a bug until proven otherwise.
6. No `order by` inside models unless a consumer needs it; sorting large results is expensive.
7. `union all` unless duplicates must be removed.
8. Large incremental tables: build in date order and filter on that date; consider a clustering key only after measuring.

## Paid accelerators: use only after measuring

| Feature | Helps | Costs | Check first |
|---|---|---|---|
| Clustering key (automatic clustering) | Large tables (multi-TB) filtered on the same columns | Serverless credits to keep the table sorted as it changes | `SYSTEM$CLUSTERING_INFORMATION` depth, and whether most queries filter on that column |
| Search optimization | Selective point lookups (`where id = ...`) on large tables | Serverless build and maintenance, plus storage | Queries returning a few rows out of billions |
| Query acceleration service | Occasional huge scans on an otherwise small warehouse | Serverless credits per accelerated query | `SYSTEM$ESTIMATE_QUERY_ACCELERATION('<query_id>')` |
| Materialized view | One hot aggregation over one large table | Serverless refresh | Read frequency vs change frequency |

## Caches

| Cache | Lives in | Reused when | Lasts |
|---|---|---|---|
| Result cache | Cloud services | Same query text, same role privileges, data unchanged | 24 hours from last reuse (up to 31 days) |
| Warehouse (local disk) cache | The running warehouse | Same data read again on the same warehouse | Until the warehouse suspends |
| Metadata | Cloud services | `count(*)`, `min`, `max` on whole tables | Always |

Auto-suspend trades the warehouse cache for credits. For dbt, suspend fast (60 seconds). For a busy BI warehouse, a longer suspend can be cheaper overall.

## Prerequisites

- Lab 1 complete
