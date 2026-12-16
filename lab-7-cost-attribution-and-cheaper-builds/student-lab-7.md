# Student Lab 7: Cost Attribution and Cheaper Builds

## What your instructor gave you

| Item | Value |
|---|---|
| Lab SQL | [cost-attribution.sql](cost-attribution.sql), [weekly-cost-review.sql](weekly-cost-review.sql) |
| Yesterday's attribution results | Shared by the instructor (attribution lags by several hours) |

## Resources you'll create yourself

None new. You change your project and your schema settings.

---

## Part 1: Spend baseline

Run section 1 of [cost-attribution.sql](cost-attribution.sql).

| Service | Credits billed (30 days) |
|---|---|
| Warehouse metering | |
| Largest serverless line | |
| Cloud services (after adjustment) | |

---

## Part 2: Cost per model, per user, idle

Run sections 2, 3 and 4. If your own runs are not there yet, use the instructor's results from yesterday.

| Question | Answer |
|---|---|
| Most expensive dbt model | |
| Its share of all dbt credits | |
| Most expensive user | |
| Idle share of your warehouse | |

---

## Part 3: Full rebuild vs incremental, measured

### 3.1 Full rebuild cost
```bash
cd dbt-project
dbt run --select fct_order_lines --full-refresh --vars '{tpch_schema: TPCH_SF10}'
```

### 3.2 Incremental cost
```bash
dbt run --select fct_order_lines --vars '{tpch_schema: TPCH_SF10}'
```

### 3.3 Compare
Run section 5 of the SQL (no lag: it reads today's query history).

| Run | Query type | Rows inserted / updated | Seconds | Estimated credits |
|---|---|---|---|---|
| Full refresh | CREATE_TABLE_AS_SELECT | | | |
| Incremental | MERGE | | | |

Multiply the difference by 365 nightly runs. That is the saving one config line buys.

### 3.4 Make the merge cheaper still
The merge scans the whole target table to match keys. Add an incremental predicate so it only
scans recent rows of the target. In the `fct_order_lines.sql` config block, after `on_schema_change`:
```sql
        incremental_predicates=[
            "DBT_INTERNAL_DEST.shipped_date >= dateadd(day, -30, '1998-12-01'::date)"
        ],
```
TPC-H data ends on 1998-12-01, so that date stands in for today. In a real project use
`current_date()`, and make sure the window is wider than the model's lookback, or the merge
will insert duplicates instead of updating.

Run 3.2 again and compare seconds. Remove it if it does not help: always measure.

---

## Part 4: Storage

Run section 6. Then the `alter schema ... data_retention_time_in_days = 1` line, and section 6 again later.

| Table | Transient? | Time Travel GB | Fail-safe GB |
|---|---|---|---|
| `FCT_ORDER_LINES` | | | |
| `CUSTOMERS_SNAPSHOT` | | | |

Why does only the snapshot have Fail-safe bytes?

---

## Part 5: Dead marts and stale schemas

Run sections 7 and 8. In a real account, every mart with no reads in 90 days is a candidate to
deprecate (set a `deprecation_date` in YAML, tell its owner), then delete.

---

## Part 6: The weekly review

Run all five checks in [weekly-cost-review.sql](weekly-cost-review.sql) and fill in one row of this
template. This is the routine you leave the workshop with.

| Week | Total credits | vs last week | Top model | Idle share (worst warehouse) | Remote spill queries | AI credits | Action |
|---|---|---|---|---|---|---|---|
| | | | | | | | |

> **Ask AI**
> ```
> Here are my Snowflake cost numbers for the week: [paste the five checks]. As a FinOps-minded
> analytics engineer, rank the three actions with the biggest saving for the least effort,
> and say what you would measure next week to confirm each one worked.
> ```

---

## Assignment: a cost case for one model

Pick your most expensive model. Write five lines: what it costs per month, why, the change you
would make, the expected saving, and how you will prove it with the queries in this lab.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| Sections 2 to 4 return nothing for your user | `QUERY_ATTRIBUTION_HISTORY` lags by several hours | Use the instructor's results; check again tomorrow |
| Section 5 shows no MERGE | Model ran as full refresh both times | Run 3.2 without `--full-refresh` |
| Section 7 errors on `ACCESS_HISTORY` | Standard Edition account | Needs Enterprise Edition; workshop accounts have it |
| `incremental_predicates` error | Quoting in the config | Copy the line exactly; `DBT_INTERNAL_DEST` must be uppercase |
