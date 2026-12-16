# Lab 4: CI/CD

How changes reach production safely: every pull request is linted, built and tested on
Snowflake in its own schemas before anyone can merge, and production only ever runs from `main`.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-4.md](student-lab-4.md) | Put the project in GitHub, add secrets, open a pull request, watch CI block a bad change, deploy, then watch slim CI build only what changed |
| [zero-copy-clone.sql](zero-copy-clone.sql) | Cloning production for integration testing |

## What students will learn

- Dev, CI and prod environments, and how `generate_schema_name` keeps them apart
- The pull request pipeline and why the steps run in this order
- Slim CI: `state:modified+` with `--defer`, so CI builds only what changed and reads everything else from production
- Deploying only from `main`, on merge and on a schedule
- Zero-copy clones for testing against production-sized data
- Pull request template, CODEOWNERS and the breaking-change process

## Environments

| Environment | Who runs it | Database and schemas | Credentials |
|---|---|---|---|
| dev | Each developer | `<dev db>.dbt_<user>_*` | Personal key pair |
| ci | GitHub Actions, per pull request | `<ci db>.pr_<number>_*`, dropped when the PR closes | CI service user, key in GitHub secrets |
| prod | GitHub Actions, on merge to `main` and daily | `<prod db>.staging`, `.marts`, ... | Prod service user, key in GitHub secrets |

## The workflows

All three live in [`dbt-project/.github/workflows/`](../dbt-project/.github/workflows/).

| Workflow | Trigger | Steps |
|---|---|---|
| `dbt-ci.yml` | Pull request to `main` | 1. SQLFluff lint. 2. Download the last production `manifest.json`. 3. `dbt build --select state:modified+ --defer --state prod-artifacts`: unit tests, then changed models and everything downstream, then their data tests. |
| `dbt-deploy.yml` | Push to `main`, daily schedule, manual | `dbt source freshness`, `dbt build --target prod`, save `manifest.json` for CI |
| `dbt-pr-cleanup.yml` | Pull request closed | Drops `pr_<number>*` schemas (`macros/drop_pr_schemas.sql`) |

**Why this order:** lint costs nothing and fails fastest. Unit tests run before the model is
built, so broken logic never reaches a warehouse. Data tests run on the built tables.

**Why defer:** without `--defer`, CI must rebuild every upstream model of the one you changed.
With it, unchanged parents are read straight from production, which is also a real integration
test: your change runs against production data.

## Zero-copy clone

`create database ci_db clone prod_db;` copies metadata, not data. It is instant, costs no
storage until either copy changes, and gives CI a full production-sized copy that cannot harm
production. Use it when CI needs to write to tables that defer would otherwise read from prod,
for example to test an incremental model's merge on real volumes.

## Breaking changes

A public mart's columns are a promise to its consumers (dashboards, agents, other teams).
1. The contract fails CI if a column or type changes by accident.
2. An intended breaking change ships as a new model **version** (`versions:` in YAML), with
   the old version kept and given a `deprecation_date`.
3. Exposures show who is affected before you merge.

## Standards from this lab

1. Nobody runs prod from a laptop. Prod runs only from `main` through the deploy workflow.
2. Every pull request passes lint, unit tests, a slim build and data tests before merge.
3. `main` is protected: pull requests only, one approving review from CODEOWNERS, CI green.
4. CI schemas are dropped when the pull request closes.
5. Service users for CI and prod authenticate with key pairs stored as repository secrets.

## Prerequisites

- Lab 3 complete
- A GitHub account
