# Lab 1: Snowflake for Analytics Engineers

How Snowflake stores data, runs queries and bills for them, explained from the seat of someone
who writes dbt models. Everything later in the workshop builds on these four ideas: micro-partitions,
table types, warehouses and roles.

## Lab guide

| File | Purpose |
|---|---|
| [student-lab-1.md](student-lab-1.md) | Log in, explore the architecture, create each table type, read warehouse settings, connect dbt with a key pair |
| [table-types.sql](table-types.sql) | The SQL used in Part 3 |

## What students will learn

- The three layers (storage, compute, cloud services) and which one each dbt command pays for
- How micro-partitions and their metadata let Snowflake skip data (pruning)
- Every table and view type, and which ones a dbt project should create
- Warehouse sizes, credits per hour and how per-second billing works
- How to connect dbt with a key pair instead of a password

## Concepts

### Architecture

| Layer | What it does | What it costs |
|---|---|---|
| Storage | Holds tables as compressed, columnar **micro-partitions** (50 to 500 MB uncompressed each), with min/max metadata per column | Monthly storage per TB, including Time Travel and Fail-safe copies |
| Compute | **Virtual warehouses** run queries. Each is an independent cluster. | Credits per second while running (60-second minimum each time it resumes) |
| Cloud services | Login, query compilation, metadata, result cache | Free up to 10% of daily warehouse usage; billed above that |

**Why it matters for dbt:** every `dbt build` is warehouse time. A model that scans fewer
micro-partitions finishes sooner and costs less. Pruning (Lab 5) depends on how data is laid out
in those partitions.

### Table types

| Type | Persists | Time Travel | Fail-safe | Use in a dbt project |
|---|---|---|---|---|
| Permanent | Until dropped | 0 or 1 day (Standard); 0 to 90 days (Enterprise and above) | 7 days | Snapshots and anything you cannot rebuild |
| Transient | Until dropped | 0 or 1 day | None | **dbt-snowflake's default for tables and incremental models.** Rebuildable data needs no Fail-safe. |
| Temporary | Until the session ends | 0 or 1 day | None | dbt uses these internally while building incremental models |
| Dynamic | Until dropped | As permanent or transient | As its type | Declarative pipelines refreshed to a target lag (`materialized='dynamic_table'`) |
| Iceberg | Until dropped | Depends on catalog | Depends on catalog | Data that must stay in open Apache Iceberg format in your own storage |
| External | Metadata only | None | None | Querying files in a stage without loading them |
| Hybrid | Until dropped | Limited (check docs) | Limited (check docs) | Fast single-row reads and writes (operational lookups). Cannot be transient or temporary. Not for marts. |

| View type | Use |
|---|---|
| Standard view | dbt staging models |
| Secure view | Data sharing, or hiding view logic; slower because the optimizer cannot see inside it |
| Materialized view | A pre-computed result over one table, kept current by Snowflake (Enterprise). Serverless refresh cost. |
| Semantic view | Business metrics and relationships for BI tools and AI agents (Lab 8) |

### Warehouses and billing

| Size | XS | S | M | L | XL | 2XL | 3XL | 4XL | 5XL | 6XL |
|---|---|---|---|---|---|---|---|---|---|---|
| Credits per hour (Gen1 standard) | 1 | 2 | 4 | 8 | 16 | 32 | 64 | 128 | 256 | 512 |

- Billed per second while running, with a **60-second minimum** every time the warehouse resumes.
- Each size up doubles the price per hour. It only pays off if the work runs at least twice as fast.
- **Multi-cluster** (Enterprise): adds clusters of the same size for concurrency. Cost is size times running clusters.
- **Snowpark-optimized** warehouses have more memory per node, for Python and ML work, not for SQL models.
- **Gen2 standard** warehouses run on newer hardware at a different credit rate. Check Snowflake's
  Service Consumption Table for your region before comparing.

### Roles

Snowflake grants privileges to roles, and roles to users. A dbt project needs at least:
a loader role that writes raw data, a transformer role that reads raw and writes analytics,
a reporter role that reads marts, and (Lab 9) an agent role that reads only what AI is allowed to see.

## Standards from this lab

1. dbt tables are transient unless the data cannot be rebuilt from source.
2. Snapshots are permanent tables.
3. Every warehouse starts at XS with `AUTO_SUSPEND = 60` and is sized up only with evidence (Lab 6).
4. Every tool (dbt, BI, agents) has its own role and its own user. No shared logins.
5. dbt and agents authenticate with a key pair, OAuth or a scoped access token. Never a password.

## Prerequisites

- Your Snowflake login from the instructor
- Python 3.10 to 3.13, `git` and `openssl` on your laptop
