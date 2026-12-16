# Student Lab 3: Code Quality and Testing

## What your instructor gave you

| Item | Value |
|---|---|
| Lint rules | `dbt-project/.sqlfluff` |
| Hooks | `dbt-project/.pre-commit-config.yaml` |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| A badly written model (deleted at the end) | `models/marts/core/bad_model.sql` |
| Stored test failures | `QUICKLABS_<USER>_DB.DBT_<USER>_TEST_FAILURES.*` |

---

## Part 1: Lint

### 1.1 Lint the project
```bash
cd dbt-project
sqlfluff lint models tests
```
Expected: `All Finished!` with no violations.

### 1.2 Write a bad model
Create `models/marts/core/bad_model.sql`:
```sql
SELECT O.Order_Id, c.customer_name, Sum(net_amount_usd) total
FROM {{ ref('fct_orders') }} O JOIN {{ ref('dim_customers') }} c ON O.customer_id=c.customer_id
GROUP BY 1,2
```
```bash
sqlfluff lint models/marts/core/bad_model.sql
```
Read each violation code: capitalisation, implicit alias, unqualified column, positional group by.

### 1.3 Let SQLFluff fix what it can
```bash
sqlfluff fix models/marts/core/bad_model.sql
sqlfluff lint models/marts/core/bad_model.sql
```
Some rules (like the unqualified `net_amount_usd`) need a human. Fix them by hand until lint passes.

---

## Part 2: Pre-commit

```bash
cd ..                 # repository root
git init              # skip if already a git repo
pip install pre-commit
cd dbt-project && pre-commit install
git add -A && git commit -m "lab 3"
```
The first run downloads the hooks. Then:

1. Add `select * from snowflake_sample_data.tpch_sf1.orders` to `bad_model.sql` and commit again.
   `check-script-has-no-table-name` blocks it.
2. Remove that line, remove the model's description from YAML (if you added one) and commit.
   Note which hook complains.
3. Delete `bad_model.sql` when done.

---

## Part 3: IDE setup

### PyCharm (Professional)
1. **Settings → Languages & Frameworks → Template Languages**: Template language **Jinja2**,
   and add **SQL** under *Template file types*. `{{ ref() }}` and `{% if %}` now highlight and
   unbalanced Jinja tags are flagged as you type.
2. **Settings → Languages & Frameworks → SQL Dialects**: set the project dialect to **Snowflake**.
3. **Settings → Tools → File Watchers** (or **External Tools**): add a tool that runs
   `dbt parse` in `dbt-project/` so a Jinja or YAML error shows up when you save.
4. Point the project interpreter at `dbt-project/.venv`.

### VS Code
1. Install the **SQLFluff** extension and set it to use the project's `.sqlfluff`.
2. Install **dbt Power User** (works with dbt Core) for go-to-definition on `ref()`, compiled SQL preview and lineage.
3. Select `dbt-project/.venv` as the Python interpreter.

Check: break a Jinja tag on purpose (`{% if is_incremental() %}` with no `{% endif %}`) and
confirm your IDE flags it before you run dbt.

---

## Part 4: Break it three ways

### 4.1 Unit test catches wrong logic
In `fct_order_lines.sql`, change `(1 - line_items.discount_rate)` in `net_amount_usd` to `(1 + line_items.discount_rate)`.
```bash
dbt test --select test_type:unit
```
The unit test fails and shows expected vs actual rows. No table was touched. Undo the change.

### 4.2 Contract catches a type change
In `fct_orders.sql`, change `cast(order_lines.net_amount_usd as number(14, 2))` to `cast(order_lines.net_amount_usd as varchar)`.
```bash
dbt build --select fct_orders
```
dbt stops before creating the table: the contract says `number(14, 2)`. Undo the change.

### 4.3 Data test catches bad data, and stores it
Add a test that must fail. In `_core__models.yml`, under `fct_orders.order_priority`, add:
```yaml
        data_tests:
          - accepted_values:
              arguments:
                values: ['1-URGENT', '2-HIGH']
```
```bash
dbt test --select fct_orders
```
```sql
show tables in schema quicklabs_<USER>_db.dbt_<USER>_test_failures;
select * from quicklabs_<USER>_db.dbt_<USER>_test_failures.<table name from above> limit 10;
```
The failing values are stored for whoever investigates. Remove the test.

> **Ask AI**
> ```
> Here is my dbt testing strategy: unit tests for calculations, unique/not_null/relationships
> on keys, accepted_values at warn, contracts on public marts, singular tests for business
> rules. For a revenue fact table on Snowflake, what failure would still get through,
> and which test would catch it?
> ```

---

## Assignment: test your Lab 2 dimension

For `dim_parts` from Lab 2, add: key tests, an enforced contract, a unit test for any calculated
column, and a singular test for one business rule you can state in plain words. Commit through
pre-commit.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| SQLFluff: `Undefined jinja template variable` | A macro the linter does not know | Add a stub in `lint_library/`, or add the file to `.sqlfluffignore` |
| pre-commit `dbt-parse` fails | Env vars not set in this terminal | `source ~/.snowflake/workshop.env` |
| pre-commit very slow the first time | Hooks installing | Wait; later runs are fast |
| Unit test: `Not able to get columns for unit test` | An input model was never built | `dbt build --select +fct_order_lines --exclude fct_order_lines` first |
| Contract error on a type you did not change | Declared type differs from what Snowflake infers | Cast explicitly in the model's final CTE to the declared type |
