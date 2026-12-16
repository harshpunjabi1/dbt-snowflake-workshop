-- ---------------------------------------------------------------------
-- Student: {USER}   ({EMAIL})
-- ---------------------------------------------------------------------

-- Role. The student role owns everything the student builds.
create role if not exists quicklabs_{USER}_role;
grant role quicklabs_student to role quicklabs_{USER}_role;
grant role quicklabs_{USER}_role to role sysadmin;

-- Build warehouse: XS, suspends after 60 seconds idle, hard timeouts, daily credit cap.
create warehouse if not exists quicklabs_{USER}_wh
    warehouse_size = xsmall
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 1800
    statement_queued_timeout_in_seconds = 600
    comment = 'workshop=dbt-snowflake; owner={USER}';

create resource monitor if not exists quicklabs_{USER}_rm
    with credit_quota = 10
    frequency = daily
    start_timestamp = immediately
    triggers
        on 80 percent do notify
        on 100 percent do suspend
        on 110 percent do suspend_immediate;

alter warehouse quicklabs_{USER}_wh set resource_monitor = quicklabs_{USER}_rm;
-- MODIFY lets the student resize the warehouse in Lab 6.
grant usage, operate, monitor, modify on warehouse quicklabs_{USER}_wh to role quicklabs_{USER}_role;

-- Database the student owns. dbt builds every schema inside it.
create database if not exists quicklabs_{USER}_db;
grant ownership on database quicklabs_{USER}_db to role quicklabs_{USER}_role copy current grants;
grant ownership on schema quicklabs_{USER}_db.public to role quicklabs_{USER}_role copy current grants;

-- Agent objects for Labs 9 and 10. The student owns the agent role, so they decide what it can read.
create role if not exists quicklabs_{USER}_agent_role;
grant ownership on role quicklabs_{USER}_agent_role to role quicklabs_{USER}_role;
grant database role snowflake.cortex_user to role quicklabs_{USER}_agent_role;

create warehouse if not exists quicklabs_{USER}_agent_wh
    warehouse_size = xsmall
    auto_suspend = 60
    auto_resume = true
    initially_suspended = true
    statement_timeout_in_seconds = 120
    statement_queued_timeout_in_seconds = 60
    comment = 'workshop=dbt-snowflake; owner={USER}; purpose=ai-agent';

create resource monitor if not exists quicklabs_{USER}_agent_rm
    with credit_quota = 2
    frequency = daily
    start_timestamp = immediately
    triggers
        on 75 percent do notify
        on 100 percent do suspend_immediate;

alter warehouse quicklabs_{USER}_agent_wh set resource_monitor = quicklabs_{USER}_agent_rm;
grant ownership on warehouse quicklabs_{USER}_agent_wh to role quicklabs_{USER}_role copy current grants;

-- Student login. Password is temporary; Snowsight forces a change and MFA enrolment.
create user if not exists quicklabs_{USER}
    type = person
    login_name = '{EMAIL}'
    email = '{EMAIL}'
    password = '{TEMP_PASSWORD}'
    must_change_password = true
    default_role = quicklabs_{USER}_role
    default_warehouse = quicklabs_{USER}_wh
    default_namespace = quicklabs_{USER}_db.public;
grant role quicklabs_{USER}_role to user quicklabs_{USER};
-- Lets the student register their own key pair for dbt (Lab 1).
grant modify programmatic authentication methods on user quicklabs_{USER} to role quicklabs_{USER}_role;

-- Agent service user (no password). The student creates its access token in Lab 9.
create user if not exists quicklabs_{USER}_agent
    type = service
    default_role = quicklabs_{USER}_agent_role
    default_warehouse = quicklabs_{USER}_agent_wh
    comment = 'AI agent identity for {USER}';
grant role quicklabs_{USER}_agent_role to user quicklabs_{USER}_agent;
grant modify programmatic authentication methods on user quicklabs_{USER}_agent to role quicklabs_{USER}_role;
alter user quicklabs_{USER}_agent set authentication policy quicklabs_admin.policies.quicklabs_agent_auth_policy;
-- Every query the agent runs carries this tag, so its cost is attributable (Lab 10).
alter user quicklabs_{USER}_agent set query_tag = 'agent:{USER}';
