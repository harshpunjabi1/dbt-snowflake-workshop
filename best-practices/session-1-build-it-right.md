# Session 1: Build It Right

Level 1, Standard: a dbt project on Snowflake that anyone can find their way around, that tests
itself, and that cannot reach production without passing checks.

## 1. Snowflake setup for dbt

| # | Standard | How to check |
|---|---|---|
| 1.1 | Separate environments: dev, CI and prod are separate databases (or clearly separated schemas) | `show databases` |
| 1.2 | Each developer builds into their own schemas; CI builds into a schema per pull request | `generate_schema_name` macro; `show schemas` |
| 1.3 | Functional roles: loader, transformer, reporter, agent. Privileges go to roles, never to users. | `show grants to role ...` |
| 1.4 | dbt, BI tools and agents each run as their own service user (`TYPE = SERVICE`) | `show users` |
| 1.5 | Service users authenticate with key pair or OAuth. No passwords. | `desc user`: `has_password = false`, `has_rsa_public_key = true` |
| 1.6 | Only the transformer role reads raw data | `show grants on database raw` |
| 1.7 | Grants on built models come from dbt (`+grants`) or future grants, so new tables are readable immediately | `dbt_project.yml` |

## 2. Project structure and modeling

| # | Standard | How to check |
|---|---|---|
| 2.1 | Layers: sources, staging, intermediate, marts, each in its own folder | Folder tree |
| 2.2 | Staging: one model per source table, `stg_<source>__<table>`, rename and cast only, no joins or aggregations, views | Review; `dbt_project_evaluator` |
| 2.3 | Only staging reads `source()`. Everything else uses `ref()`. No hard-coded table names. | `check-script-has-no-table-name` hook |
| 2.4 | Intermediate: `int_<entity>_<verb>`, never exposed to BI tools or agents | Review; grants |
| 2.5 | Marts: `fct_` and `dim_`, by business domain, the only layer BI tools and agents read | Folder tree; grants |
| 2.6 | Every model states its grain in its description | `check-model-has-description`; review |
| 2.7 | Every model has a primary key tested `unique` and `not_null` | `dbt ls --resource-type test` |
| 2.8 | Every fact foreign key has a `relationships` test | YAML review |
| 2.9 | Surrogate keys from `dbt_utils.generate_surrogate_key`, natural key kept beside them | Review |
| 2.10 | Shared dimensions are built once and reused | Lineage graph |
| 2.11 | History through snapshots only where point-in-time questions are asked; snapshots are permanent tables | `show tables`: `kind = TABLE` |
| 2.12 | Naming: `_id` keys, `is_`/`has_` booleans, `_at` timestamps, `_date` dates, currency in money columns; same name everywhere | Review |
| 2.13 | No business logic in BI tools | Review dashboards for calculated fields |
| 2.14 | Models over about 200 lines or five joins are split into intermediate models | Review |
| 2.15 | Public marts have `access: public`, a `group` owner and an enforced contract | YAML |

## 3. Materializations on Snowflake

| # | Standard | How to check |
|---|---|---|
| 3.1 | Staging: view. Intermediate: ephemeral or view. Marts: table or incremental. Set per folder in `dbt_project.yml`. | `dbt_project.yml` |
| 3.2 | dbt tables are transient (dbt-snowflake default) unless the data cannot be rebuilt | `show tables`: `kind` |
| 3.3 | Incremental models have a `unique_key` (unless append-only), a lookback window and a deliberate `on_schema_change` | Model config |
| 3.4 | Incremental strategy chosen on purpose: `merge` for updates, `delete+insert` for batch replacement, `append` for immutable events, `microbatch` for large time series | Model config |
| 3.5 | Full refreshes are scheduled, never habitual; very large models set `full_refresh: false` | Job definitions |
| 3.6 | Dynamic tables only where Snowflake-managed refresh to a target lag is the requirement | Review |

## 4. SQL style and code quality

| # | Standard | How to check |
|---|---|---|
| 4.1 | One written SQL style: lowercase, import CTEs then logic CTEs then `select * from final`, explicit aliases, no `select *` in marts | `.sqlfluff` |
| 4.2 | SQLFluff runs on every commit and in CI | `.pre-commit-config.yaml`; CI workflow |
| 4.3 | Pre-commit also checks YAML, private keys, dbt parse, descriptions and tests (dbt-checkpoint) | `.pre-commit-config.yaml` |
| 4.4 | IDE flags Jinja and SQL errors before running: PyCharm Jinja2 template language with a `dbt parse` watcher, or VS Code with SQLFluff and dbt Power User | Developer setup guide |
| 4.5 | Jinja only for repetition and environment logic; every macro documented | `macros/*.yml` |
| 4.6 | dbt and package versions pinned; upgrades through a pull request | `requirements.txt`, `packages.yml` |

## 5. Testing

| # | Standard | How to check |
|---|---|---|
| 5.1 | Unit tests on every non-trivial calculation and on incremental logic | `dbt ls --resource-type unit_test` |
| 5.2 | Data tests: keys, relationships, accepted values (warn) | `dbt ls --resource-type test` |
| 5.3 | Singular tests for business rules stated in plain words | `tests/` |
| 5.4 | Enforced contracts on every public mart | YAML |
| 5.5 | Source freshness on every source that feeds a mart | `dbt source freshness` |
| 5.6 | Failed rows stored (`store_failures`) | `dbt_project.yml` |
| 5.7 | Every production incident adds a test | Incident log |

## 6. CI/CD

| # | Standard | How to check |
|---|---|---|
| 6.1 | Every pull request: lint, then `dbt build --select state:modified+ --defer --state <prod manifest>` (unit tests, models, data tests) | CI workflow |
| 6.2 | `main` is protected: pull request, CI green, one CODEOWNERS approval | Branch rules |
| 6.3 | Production runs only from `main` (on merge and on schedule), never from a laptop | Deploy workflow; query history by user |
| 6.4 | Production manifest saved after every run for slim CI | Workflow artifact |
| 6.5 | CI schemas dropped when the pull request closes | Cleanup workflow; `show schemas like 'PR_%'` |
| 6.6 | Zero-copy clones for tests that must write against production-sized data | CI design |
| 6.7 | Breaking changes to public marts ship as new model versions with a deprecation date | YAML `versions` |
| 6.8 | Pull request template with the review checklist | `.github/pull_request_template.md` |

## 7. Documentation and ownership

| # | Standard | How to check |
|---|---|---|
| 7.1 | Every mart and mart column has a description: grain, units, currency, filters | `check-model-columns-have-desc` |
| 7.2 | Descriptions persisted to Snowflake comments (`persist_docs`) | `show columns` |
| 7.3 | Every mart has an owner (`group`) | YAML |
| 7.4 | Every dashboard, app and agent reading a mart is an `exposure` | `dbt ls --resource-type exposure` |
| 7.5 | Docs site published on every production deploy | Deploy workflow |
