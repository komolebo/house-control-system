-- Test data for the cloud database. Safe to run again: it does nothing when the test users exist.
CREATE EXTENSION IF NOT EXISTS pgcrypto;
SELECT EXISTS (SELECT 1 FROM users WHERE login = 'owner') AS seeded \gset
\if :seeded
  \echo 'Test data is already there'
\else
BEGIN;
INSERT INTO users (full_name, login, email, password, phone, "createdAt", "updatedAt") VALUES
  ('Test Owner', 'owner', 'owner@homenet.test', crypt(:'pass', gen_salt('bf', 10)), '+380000000001', now(), now()),
  ('Test Guest', 'guest', 'guest@homenet.test', crypt(:'pass', gen_salt('bf', 10)), '+380000000002', now(), now());
INSERT INTO auth (activated, "userAuthId", "createdAt", "updatedAt")
  SELECT true, id, now(), now() FROM users WHERE login IN ('owner', 'guest');
INSERT INTO preferences (phone_verified, email_verified, "uId", "createdAt")
  SELECT false, true, id, now() FROM users WHERE login IN ('owner', 'guest');
INSERT INTO devices (name, ip, hex, last_connected, active, version, "createdAt", "updatedAt") VALUES
  -- the back end looks devices up by a lower-case hex
  ('Test tablet', '127.0.0.1', 'a1b2c3d4', now(), true, '1.0.0', now(), now());
INSERT INTO roles (role, alias, "userId", "deviceId", "createdAt", "updatedAt")
  SELECT CASE u.login WHEN 'owner' THEN 'OWNER' ELSE 'GUEST' END::"enum_roles_role", 'Test tablet', u.id, d.id, now(), now()
  FROM users u, devices d WHERE u.login IN ('owner', 'guest') AND d.hex = 'a1b2c3d4';
COMMIT;
\endif
