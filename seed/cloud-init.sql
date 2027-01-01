-- Runs once, when the cloud database is created.
-- The cloud back end cannot create the roles table on an empty database: it makes the type from the
-- names in RoleValues (Owner, Guest) but uses the values (OWNER, GUEST). With the type already
-- there, it only adds to it. Remove this file when that is fixed in house-control-cloud.
CREATE TYPE "enum_roles_role" AS ENUM ('OWNER', 'GUEST', 'CHILD', 'NONE');
