# Instructor Setup

Creates everything students need on a single Snowflake account (a trial account works:
trials are Enterprise Edition, which Labs 5 to 7 need for multi-cluster, Time Travel up to
90 days and `ACCESS_HISTORY`).

## Files

| File | Purpose |
|---|---|
| [01_admin_setup.sql](01_admin_setup.sql) | Run once as ACCOUNTADMIN: sample data, shared student role, reporter role, agent authentication policy, account-level timeout |
| [generate_student_sql.py](generate_student_sql.py) | Reads `students.csv`, writes `02_create_students.sql`, `99_teardown.sql` and `student_passwords.csv` |
| [student_template.sql](student_template.sql) | What each student gets: role, XS warehouse with timeouts and a daily resource monitor, owned database, agent role, agent warehouse (2 credits a day), person user, service user for the agent |
| [teardown_template.sql](teardown_template.sql) | Drops all of a student's objects |
| [students.csv.example](students.csv.example) | One `email` column |

## Steps

1. Run `01_admin_setup.sql` in a Snowsight worksheet as ACCOUNTADMIN.
2. Copy `students.csv.example` to `students.csv` and list the class emails.
3. Generate the student SQL:
   ```bash
   python generate_student_sql.py students.csv
   ```
4. Run `02_create_students.sql` as ACCOUNTADMIN.
5. Send each student their row from `student_passwords.csv`. Never commit that file.
6. After the workshop, run `99_teardown.sql`.

## Cost envelope

Each student is capped at 10 credits a day on their build warehouse and 2 credits a day on
their agent warehouse. Both warehouses are XS and suspend after 60 seconds idle. A class of
20 cannot exceed 240 credits a day even if every cap is hit.

## Dry run before every batch

Run every lab end to end on the workshop account a few days before class. These steps
depend on account features that change most often, so check them first:

| Lab | Check |
|---|---|
| 1 | `alter user ... set rsa_public_key` works from the student role (needs the MODIFY PROGRAMMATIC AUTHENTICATION METHODS grant) |
| 3 | Contracts on `fct_orders` and `dim_customers` build without type mismatch errors |
| 7 | `QUERY_ATTRIBUTION_HISTORY` has data. It lags by several hours, so run Lab 7 Part 2 the day before and keep the results for class. |
| 8 | `dbt_semantic_view` package builds `sv_revenue`; Cortex Analyst is available in the account's region (cross-region inference may need enabling: `alter account set cortex_enabled_cross_region = 'any_region';`) |
| 9 | Agent user can create a programmatic access token under `quicklabs_agent_auth_policy`; MCP endpoint answers `tools/list`; agent role can query `sv_revenue` with SELECT on the semantic view only |
