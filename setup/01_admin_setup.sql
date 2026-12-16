-- =====================================================================
-- Run once per workshop account, as ACCOUNTADMIN, before students arrive.
-- Creates the shared roles every student role inherits.
-- =====================================================================
use role accountadmin;

-- 1. Sample data. Most accounts already have it; this recreates it if it was dropped.
create database if not exists snowflake_sample_data from share sfc_samples.sample_data;

-- 2. Admin database for workshop-level objects (policies).
create database if not exists quicklabs_admin;
create schema if not exists quicklabs_admin.policies;

-- 3. Shared student role: what every student needs, nothing more.
create role if not exists quicklabs_student;
grant imported privileges on database snowflake_sample_data to role quicklabs_student;

-- Cost labs (5, 6, 7, 10) read SNOWFLAKE.ACCOUNT_USAGE.
-- Workshop only: this lets students see account-wide usage. In a client account,
-- grant the narrower SNOWFLAKE database roles instead.
grant imported privileges on database snowflake to role quicklabs_student;

-- Semantic views and Cortex Analyst (Labs 8 to 10).
grant database role snowflake.cortex_user to role quicklabs_student;

-- 4. Read-only role for BI tools. dbt grants SELECT on marts to it (dbt_project.yml +grants).
create role if not exists quicklabs_reporter;

-- 5. Workshop only: lets agent service users authenticate with a programmatic
-- access token without a network policy. In production, attach a network policy instead.
create authentication policy if not exists quicklabs_admin.policies.quicklabs_agent_auth_policy
    pat_policy = (network_policy_evaluation = enforced_not_required)
    comment = 'Workshop only. Production agents must sit behind a network policy.';

-- 6. Account-level safety net: no query in this account runs longer than 1 hour.
alter account set statement_timeout_in_seconds = 3600;
