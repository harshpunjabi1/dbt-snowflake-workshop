# Student Lab 8: Semantic Layer

## What your instructor gave you

| Item | Value |
|---|---|
| Semantic view model | `dbt-project/models/semantic/sv_revenue.sql` |
| Eval tests | `dbt-project/tests/evals/` |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| Semantic view | `QUICKLABS_<USER>_DB.DBT_<USER>_SEMANTIC.SV_REVENUE` |

---

## Part 1: Build it

```bash
cd dbt-project
dbt build --select +sv_revenue path:tests/evals
```
```sql
use role quicklabs_<USER>_role;
show semantic views in schema quicklabs_<USER>_db.dbt_<USER>_semantic;
describe semantic view quicklabs_<USER>_db.dbt_<USER>_semantic.sv_revenue;
```
`describe` lists every table, relationship, fact, dimension and metric with its synonyms and comments.

---

## Part 2: Query it with SQL

```sql
select *
from semantic_view(
    quicklabs_<USER>_db.dbt_<USER>_semantic.sv_revenue
    dimensions customers.region, orders.order_year
    metrics orders.net_revenue, orders.order_count
)
where order_year = 1995
order by net_revenue desc;
```
No joins, no `group by`: the view knows how `orders` relates to `customers` and how each metric aggregates.

---

## Part 3: Check that descriptions reached Snowflake

```sql
show columns in table quicklabs_<USER>_db.dbt_<USER>_marts.fct_orders;
```
The `comment` column holds the descriptions from `_core__models.yml`. This is what an agent reads
to understand a column.

---

## Part 4: Ask Cortex Analyst

1. In Snowsight, open **AI & ML → Cortex Analyst**.
2. Choose your database, the `DBT_<USER>_SEMANTIC` schema and `SV_REVENUE`.
3. Ask: **What was revenue by territory in 1995?**
4. Open the generated SQL. Note that "revenue" mapped to `net_revenue` and "territory" to `region` through the synonyms.
5. Compare the numbers with Part 2.
6. Ask something the view cannot answer: **What was revenue by product category?** A well-built
   semantic layer makes the agent say it cannot answer, instead of guessing.

---

## Part 5: Break a metric, watch the eval catch it

In `sv_revenue.sql`, change:
```sql
    orders.net_revenue as sum(orders.net_amount)
```
to
```sql
    orders.net_revenue as avg(orders.net_amount)
```
```bash
dbt build --select sv_revenue path:tests/evals
```
`eval_net_revenue_by_region` fails and lists the regions where the semantic answer no longer
matches the marts. In CI, this blocks the pull request. Undo the change and rebuild.

> **Ask AI**
> ```
> Here is my Snowflake semantic view definition: [paste sv_revenue.sql]. Which business
> questions would an analyst ask that it cannot answer, which synonyms are missing, and which
> metrics would you add first? Suggest three verified queries for it.
> ```

---

## Assignment: add a metric and its eval

Add `orders.return_rate` (share of order lines returned) end to end: the column in the right mart,
its description, the metric with synonyms and a comment in `sv_revenue`, and an eval test in
`tests/evals/` that compares the semantic answer with a direct query. Get it through CI.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `materialization semantic_view not found` | Package not installed | `dbt deps` |
| `Unsupported feature 'SEMANTIC VIEW'` or Cortex Analyst missing | Region or account setting | Instructor enables cross-region inference (see `setup/README.md`) |
| Semantic view builds but `describe` shows no comments | Comments only on the view, not columns | Check the `comment =` lines in `sv_revenue.sql` |
| Eval test fails right after a clean build | Marts rebuilt after the semantic view, or a partial build | `dbt build --select +sv_revenue path:tests/evals` |
| Cortex Analyst answers in a different number format | Display formatting only | Compare the SQL, not the formatting |
