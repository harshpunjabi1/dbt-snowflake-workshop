# Lab 3: Code Quality and Testing

How a team keeps hundreds of dbt models readable and correct: one SQL style enforced by a
linter, checks that run before code leaves a laptop, and a testing strategy where each kind of
test catches a different kind of mistake.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-3.md](student-lab-3.md) | Lint and fix SQL, install pre-commit, set up the IDE, break the model three ways and watch each test catch it |

## What students will learn

- The SQL style this project follows, and how SQLFluff enforces it
- Pre-commit hooks: SQLFluff, YAML checks, secret detection and dbt-checkpoint
- IDE setup in PyCharm and VS Code so Jinja errors show up before you run anything
- Which test to write for which risk: unit, data, contract, singular, freshness
- Storing failed rows and setting severity

## SQL style

| Rule | Example in this project |
|---|---|
| Lowercase keywords, functions and identifiers | every model |
| Import CTEs first (one per `ref` or `source`), then logic CTEs, then `select * from final` | `fct_orders.sql` |
| Name every column in marts; `select *` only from a CTE | `dim_customers.sql` |
| Explicit `as` for every alias; qualify columns when more than one table is joined | `int_customers_with_geography.sql` |
| `union all` unless duplicates must be removed | |
| `qualify` instead of a subquery for window-function filters | |
| Jinja only for repetition and environment logic; anything non-obvious becomes a documented macro | `macros/` |

The rules live in [`dbt-project/.sqlfluff`](../dbt-project/.sqlfluff). They use the **jinja
templater** with dbt builtins so linting works offline, without a Snowflake login. Package macros
(`dbt_utils`) are stubbed in `lint_library/` for the linter only.

## Pre-commit hooks

Configured in [`dbt-project/.pre-commit-config.yaml`](../dbt-project/.pre-commit-config.yaml):

| Hook | Blocks a commit when |
|---|---|
| `check-yaml`, `end-of-file-fixer`, `trailing-whitespace` | YAML is invalid or files are untidy |
| `detect-private-key` | Someone tries to commit a key, such as `rsa_key.p8` |
| `sqlfluff-lint`, `sqlfluff-fix` | SQL breaks the style rules |
| `dbt-parse` | The project does not parse (bad Jinja, bad YAML, bad `ref`) |
| `check-script-has-no-table-name` | A model hard-codes a table name instead of `ref()` or `source()` |
| `check-model-has-description`, `check-model-has-tests` | A staging model or mart has no description or no test |
| `check-model-columns-have-desc` | A mart column has no description |

## Testing strategy

| Test | Catches | Runs | In this project |
|---|---|---|---|
| **Unit test** | Wrong logic, on fixed inputs, before the model is built | `dbt build` (before the model) or `dbt test --select test_type:unit` | `test_fct_order_lines_net_amount` |
| **Data test** (generic) | Bad data: duplicates, nulls, broken keys, unexpected values | After the model builds | `unique`, `not_null`, `relationships`, `accepted_values` |
| **Singular test** | A business rule, written as a query that returns failing rows | After the model builds | `assert_net_amount_not_above_gross` |
| **Model contract** | A mart's columns or types changing by accident | Before the table is created | `fct_orders`, `dim_customers` |
| **Source freshness** | Upstream data that stopped arriving | `dbt source freshness`, before the build | Configure on real sources with `loaded_at_field` |
| **Integration test** | The changed models working against production-sized data | CI (Lab 4) | Slim CI with defer |

Rules:
1. Every model: primary key `unique` and `not_null`.
2. Every fact foreign key: `relationships` to its dimension.
3. Every non-trivial calculation (discounts, currency, fiscal dates, incremental logic): a unit test.
4. Every public mart: an enforced contract.
5. Status and type columns: `accepted_values` at `warn` severity.
6. Failed rows are stored (`+store_failures: true`) so whoever is on call can see what broke.
7. Every production incident gets a test, so the same bug cannot return.

Source freshness example for a real loaded source:
```yaml
sources:
  - name: shop
    config:
      loaded_at_field: _loaded_at
      freshness:
        warn_after: {count: 6, period: hour}
        error_after: {count: 24, period: hour}
```

## Prerequisites

- Lab 2 complete: the project builds
