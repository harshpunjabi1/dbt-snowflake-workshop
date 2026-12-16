# dbt Project: TPC-H on Snowflake

The project every lab works in. It is also a working template: copy it into a new repository and
replace the TPC-H sources with your own.

| Path | What it shows |
|---|---|
| `models/staging/tpch/` | One view per source table: rename and cast only |
| `models/intermediate/` | Ephemeral reusable logic |
| `models/marts/core/` | `dim_customers`, `fct_orders` (contracts), `fct_order_lines` (incremental merge with lookback, unit test) |
| `models/semantic/sv_revenue.sql` | Snowflake semantic view built by dbt |
| `snapshots/` | SCD Type 2 history (permanent table) |
| `tests/singular/` | Business-rule test |
| `tests/evals/` | Semantic view vs marts: same answer or CI fails |
| `macros/generate_schema_name.sql` | Per-developer and per-PR schemas; clean names in prod |
| `macros/set_query_tag.sql` | Tags every query with `dbt:<model>` for cost per model |
| `macros/drop_pr_schemas.sql` | CI cleanup |
| `.sqlfluff`, `lint_library/` | Lint rules; runs offline |
| `.pre-commit-config.yaml` | SQLFluff, YAML, secret detection, dbt-checkpoint |
| `.github/` | CI, deploy and cleanup workflows; PR template; CODEOWNERS |
| `.claude/skills/`, `CLAUDE.md` | Skill file for the revenue agent; rules for coding agents |
| `profiles.yml.example` | dev, ci and prod targets, key-pair auth, all from environment variables |

## Quick start

```bash
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp profiles.yml.example profiles.yml      # never commit profiles.yml
export DBT_PROFILES_DIR=.                  # plus the SNOWFLAKE_* variables from Lab 1
dbt deps
dbt build
```

Validated with dbt-core 1.12.8, dbt-snowflake 1.12.6, SQLFluff 4.6.0, dbt_utils 1.4.2,
dbt_semantic_view 1.0.6: the project parses, lints clean, and every pre-commit hook passes.
Running it against Snowflake needs the instructor dry run in `../setup/README.md`.
