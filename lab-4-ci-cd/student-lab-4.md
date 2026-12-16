# Student Lab 4: CI/CD with GitHub Actions

In the workshop your own user stands in for the CI and prod service users, and your database
holds all three environments. In a real setup each environment has its own database and its
own service user.

## What your instructor gave you

| Item | Value |
|---|---|
| Workflows | `dbt-project/.github/workflows/` |
| PR template and CODEOWNERS | `dbt-project/.github/` |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| GitHub repository | `<your-github>/dbt-snowflake-<USER>` (private) |
| Prod schemas | `QUICKLABS_<USER>_DB.STAGING`, `.MARTS`, ... |
| CI schemas | `QUICKLABS_<USER>_DB.PR_<n>_*` |

---

## Part 1: Create the repository

The workflows must sit at the repository root, so the repository is the `dbt-project/` folder itself.

```bash
cp -r dbt-project ~/dbt-snowflake-<USER> && cd ~/dbt-snowflake-<USER>
rm -f profiles.yml && git init -b main
git add -A && git commit -m "initial project"
```
On GitHub, create a **private** empty repository `dbt-snowflake-<USER>`, then:
```bash
git remote add origin https://github.com/<your-github>/dbt-snowflake-<USER>.git
git push -u origin main
```

---

## Part 2: Add secrets and variables

**Settings → Secrets and variables → Actions**

| Type | Name | Value |
|---|---|---|
| Secret | `SNOWFLAKE_ACCOUNT` | `<org>-<account>` |
| Secret | `SNOWFLAKE_CI_USER`, `SNOWFLAKE_PROD_USER` | `quicklabs_<USER>` |
| Secret | `SNOWFLAKE_CI_PRIVATE_KEY`, `SNOWFLAKE_PROD_PRIVATE_KEY` | Full contents of `~/.snowflake/rsa_key.p8`, including the BEGIN and END lines |
| Variable | `SNOWFLAKE_CI_ROLE`, `SNOWFLAKE_PROD_ROLE` | `quicklabs_<USER>_role` |
| Variable | `SNOWFLAKE_CI_WAREHOUSE`, `SNOWFLAKE_PROD_WAREHOUSE` | `quicklabs_<USER>_wh` |
| Variable | `SNOWFLAKE_CI_DATABASE`, `SNOWFLAKE_PROD_DATABASE` | `quicklabs_<USER>_db` |

---

## Part 3: First production deploy

1. **Actions → dbt Deploy → Run workflow** on `main`.
2. When it is green, check Snowflake:
   ```sql
   show schemas in database quicklabs_<USER>_db;
   ```
   `STAGING`, `MARTS`, `SEMANTIC`, `SNAPSHOTS` now exist without a prefix: the prod target.
3. Open the run's **Artifacts**: `prod-manifest` is saved. CI uses it from now on.

---

## Part 4: Protect main

**Settings → Branches → Add branch ruleset** (or classic protection rule) for `main`:
- Require a pull request before merging
- Require status checks to pass: `lint` and `build`
- Block force pushes

Edit `.github/CODEOWNERS` and replace the team handles with your GitHub username.

---

## Part 5: A pull request that CI blocks, then passes

### 5.1 Break something
```bash
git checkout -b feature/order-priority
```
In `fct_orders.sql`, change `cast(orders.order_priority as varchar)` to `cast(orders.order_priority as number)`.
```bash
git commit -am "change order priority type" && git push -u origin feature/order-priority
```
Open the pull request. The template fills the description with the review checklist.

### 5.2 Read the CI run
**Checks → dbt CI → build**. Find in the log:
- `state:modified+` selected only `fct_orders` and what depends on it, not the whole project
- unchanged parents were read from prod (defer)
- the failure

### 5.3 Fix it
Undo the type change. Instead, add a new column to the `final` CTE of `fct_orders.sql`:
```sql
        cast(orders.clerk_name as varchar) as clerk_name,
```
Add `clerk_name` to `fct_orders` in `_core__models.yml` with `data_type: varchar` and a
description (the contract requires it). Push. CI goes green.

```sql
show schemas like 'PR_%' in database quicklabs_<USER>_db;
```
Your PR's schemas exist. Merge the pull request: the deploy runs, and the cleanup workflow drops the `PR_` schemas.

---

## Part 6: Zero-copy clone

Run [zero-copy-clone.sql](zero-copy-clone.sql) line by line.

> **Ask AI**
> ```
> My dbt CI on Snowflake uses state:modified+ with --defer against the production manifest.
> What changes would slip through this setup untested, and how would a zero-copy clone of
> production close that gap?
> ```

---

## Assignment: a versioned breaking change

Rename `fct_orders.net_amount_usd` to `revenue_usd` without breaking consumers: add
`versions:` to `fct_orders` in YAML, ship `v2` with the new name, keep `v1`, set a
`deprecation_date` on `v1`, and get it through CI.

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `Could not deserialize key data` | Private key secret pasted without BEGIN/END lines or with extra spaces | Re-paste the whole file content |
| CI builds the whole project every time | No prod manifest artifact yet | Run **dbt Deploy** once on `main` |
| `Download production manifest` warns, no artifact | Deploy workflow file name changed | The `workflow:` input must be `dbt-deploy.yml` |
| PR schemas not dropped | Cleanup workflow failed or PR closed before it existed | Run `dbt run-operation drop_pr_schemas --target ci` locally with `DBT_SCHEMA=pr_<n>` |
| Workflows don't run at all | `.github/` not at repository root | The repository root must be the contents of `dbt-project/` |
