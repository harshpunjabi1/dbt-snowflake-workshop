# Rules for AI coding agents in this dbt project

These rules apply to Claude Code and any other coding agent working in this repository.

## Credentials
- Use the `dev` target only. Never run against `ci` or `prod`, never read or print `profiles.yml`, keys or tokens.

## Before you finish any change
1. `dbt parse` passes.
2. `sqlfluff lint models tests` passes.
3. `dbt build --select state:modified+` (or the changed models with `+` on both sides) passes in dev.
4. New or changed marts have descriptions for every column, a grain statement and key tests.

## Modeling conventions
- Layers: `staging` (one model per source table, rename and cast only, views), `intermediate` (`int_<entity>_<verb>`, ephemeral), `marts` (`fct_` / `dim_`, tables or incremental).
- Only staging reads `source()`. Everything else uses `ref()`. No hard-coded table names.
- Import CTEs first, then logic CTEs, then `select * from final`. Lowercase SQL. Explicit `as` for aliases.
- Column names: `_id` keys, `is_`/`has_` booleans, `_at` timestamps, `_date` dates, money with currency suffix (`_usd`).
- Incremental models need a `unique_key` and a lookback window.
- Public marts have enforced contracts. Changing a contracted column means a new model version, not an edit.

## Metrics
- Metric definitions live in `models/semantic/`. Changing one requires updating or adding an eval test in `tests/evals/`.

## Cost
- Do not run `--full-refresh` unless asked.
- Do not change `snowflake_warehouse`, warehouse sizes or materializations to "speed things up" without asking.
