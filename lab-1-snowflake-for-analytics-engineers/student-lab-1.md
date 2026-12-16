# Student Lab 1: Snowflake for Analytics Engineers

## What your instructor gave you

| Item | Example |
|---|---|
| Account URL | `https://<org>-<account>.snowflakecomputing.com` |
| Login | your email |
| Temporary password | from the instructor |
| `<USER>` | `jane_doe` for jane.doe@example.com |

## Resources you'll create yourself

| Resource | Name |
|---|---|
| Schema | `QUICKLABS_<USER>_DB.LAB1` |
| Three tables | `ORDERS_PERMANENT`, `ORDERS_TRANSIENT`, `ORDERS_TEMPORARY` |
| Key pair | `~/.snowflake/rsa_key.p8` and `rsa_key.pub` |

---

## Part 1: Log in and set your context

1. Open the account URL, log in with your email and temporary password.
2. Set a new password and enrol in MFA when prompted.
3. Open **Projects → Workspaces** (or **Worksheets**) and create a new SQL file.
4. Run:
   ```sql
   use role quicklabs_<USER>_role;
   use warehouse quicklabs_<USER>_wh;
   select current_role(), current_warehouse(), current_account_name(), current_organization_name();
   ```
   Note the organization and account names. You need them in Part 5 and Lab 9.

---

## Part 2: See micro-partitions and pruning

### 2.1 Run a filtered query
```sql
select count(*), sum(o_totalprice)
from snowflake_sample_data.tpch_sf10.orders
where o_orderdate between '1995-03-01' and '1995-03-31';
```

### 2.2 Open the query profile
1. In the results pane, click **Query details → Query profile** (or open it from **Monitoring → Query History**).
2. Click the **TableScan** node.
3. Note **Partitions scanned** and **Partitions total**.

### 2.3 Run it without a filter
```sql
select count(*), sum(o_totalprice)
from snowflake_sample_data.tpch_sf10.orders;
```
Compare partitions scanned. The difference is pruning: Snowflake read the min/max metadata of each
micro-partition and skipped the ones that could not contain March 1995.

### 2.4 Run 2.1 again
It returns instantly and the profile shows **Query result reuse**: the result cache. No warehouse time was used.

> **Ask AI**
> ```
> I ran the same Snowflake query twice. The first run scanned 30 of 200 partitions,
> the second used the result cache. Explain micro-partition pruning and the result cache
> to an analyst who knows SQL but not Snowflake internals, and when each one stops working.
> ```

---

## Part 3: Table types

Open [table-types.sql](table-types.sql), replace `<USER>`, and run it one statement at a time.

| Step | What to look for |
|---|---|
| 3.1 | Three tables created |
| 3.2 | `kind` column: `TABLE`, `TRANSIENT`, `TEMPORARY`. `retention_time` column. |
| 3.3 | The transient statement fails: transient tables allow at most 1 day of Time Travel |
| 3.4 | The `at (offset => -60)` count is higher than the current count: Time Travel shows the table before the delete |
| 3.5 | `failsafe_bytes` is only ever non-zero for permanent tables. Metrics can lag, so empty rows are normal right after creation. |

**Key point:** dbt-snowflake creates tables as transient by default. That skips 7 days of
Fail-safe storage on data you can rebuild with one `dbt build`.

---

## Part 4: Read your warehouse settings

```sql
show warehouses like 'quicklabs_<USER>%';
show parameters like '%timeout%' in warehouse quicklabs_<USER>_wh;
show resource monitors like 'quicklabs_<USER>%';
```

Fill in this table from the output:

| Setting | Build warehouse | Agent warehouse |
|---|---|---|
| Size | | |
| Auto-suspend (seconds) | | |
| Statement timeout (seconds) | | |
| Queued timeout (seconds) | | |
| Resource monitor quota (credits) | | |

You will change these on purpose in Lab 6.

---

## Part 5: Connect dbt with a key pair

### 5.1 Create the key pair
```bash
mkdir -p ~/.snowflake && cd ~/.snowflake
openssl genrsa 2048 | openssl pkcs8 -topk8 -inform PEM -out rsa_key.p8 -nocrypt
openssl rsa -in rsa_key.p8 -pubout -out rsa_key.pub
chmod 600 rsa_key.p8
```

### 5.2 Register the public key on your user
Print the key without its header and footer lines:
```bash
grep -v "PUBLIC KEY" rsa_key.pub | tr -d '\n'; echo
```
In Snowsight:
```sql
alter user quicklabs_<USER> set rsa_public_key = '<paste the key here>';
desc user quicklabs_<USER>;   -- RSA_PUBLIC_KEY_FP now has a value
```

### 5.3 Install dbt
```bash
git clone <workshop repo url> && cd <repo>/dbt-snowflake-analytics-engineering/dbt-project
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
dbt --version
```

### 5.4 Configure the connection
```bash
cp profiles.yml.example profiles.yml
export SNOWFLAKE_ACCOUNT=<org>-<account>          # from Part 1, with a hyphen
export SNOWFLAKE_USER=quicklabs_<USER>
export SNOWFLAKE_PRIVATE_KEY_PATH=~/.snowflake/rsa_key.p8
export SNOWFLAKE_ROLE=quicklabs_<USER>_role
export SNOWFLAKE_WAREHOUSE=quicklabs_<USER>_wh
export SNOWFLAKE_DATABASE=quicklabs_<USER>_db
export DBT_SCHEMA=dbt_<USER>
export DBT_PROFILES_DIR=.
dbt debug
```
`All checks passed!` means you are ready for Lab 2. Put the `export` lines in a file such as
`~/.snowflake/workshop.env` and `source` it in every new terminal.

---

## Assignment: price a query

Pick any query you ran today. From **Query History**, take its execution time and your warehouse
size, and work out what it cost in credits. Then work out what it would cost on an L warehouse if it
ran 4 times faster. Which is cheaper, and why?

---

## Troubleshooting reference

| Symptom | Likely cause | Fix |
|---|---|---|
| `Object does not exist or not authorized` | Wrong role active | `use role quicklabs_<USER>_role;` |
| `SNOWFLAKE_SAMPLE_DATA does not exist` | Sample database missing | Ask the instructor to rerun `setup/01_admin_setup.sql` |
| `dbt debug`: `JWT token is invalid` | Public key not registered, or pasted with header lines | Repeat 5.2 without the `-----BEGIN/END PUBLIC KEY-----` lines |
| `dbt debug`: account not found | Account identifier wrong | Use `<org>-<account>` with a hyphen, not the full URL |
| `Insufficient privileges to operate on user` | Missing grant on your user | Ask the instructor to rerun your block from `02_create_students.sql` |
| `Env var required but not provided` | New terminal without your exports | `source ~/.snowflake/workshop.env` |
