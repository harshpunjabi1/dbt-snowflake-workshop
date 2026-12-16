-- Teardown for {USER}
drop user if exists quicklabs_{USER}_agent;
drop user if exists quicklabs_{USER};
drop database if exists quicklabs_{USER}_db;
drop warehouse if exists quicklabs_{USER}_wh;
drop warehouse if exists quicklabs_{USER}_agent_wh;
drop resource monitor if exists quicklabs_{USER}_rm;
drop resource monitor if exists quicklabs_{USER}_agent_rm;
drop role if exists quicklabs_{USER}_agent_role;
drop role if exists quicklabs_{USER}_role;
