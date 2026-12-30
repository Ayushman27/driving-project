BEGIN;
-- Preserve immutable attendance history except for:
-- 1. Automatic expiry of completed courses (padmalaya.expiring), or
-- 2. Explicit authenticated admin deletion (padmalaya.deleting_admin + deleting_enrollment).
CREATE OR REPLACE FUNCTION guard_attendance_removal() RETURNS trigger LANGUAGE plpgsql AS $$
DECLARE
  expiring boolean := current_setting('padmalaya.expiring', true) = OLD."enrollmentId"
    AND EXISTS (
      SELECT 1 FROM "Bill" b JOIN "Enrollment" e ON e.id = b."enrollmentId"
      WHERE e.id = OLD."enrollmentId" AND e.status = 'Completed' AND b."deleteAt" <= now()
    );
  admin_delete boolean := current_setting('padmalaya.deleting_enrollment', true) = OLD."enrollmentId"
    AND EXISTS (
      SELECT 1 FROM "Admin" WHERE id = current_setting('padmalaya.deleting_admin', true)
    );
BEGIN
  IF NOT expiring AND NOT admin_delete THEN
    RAISE EXCEPTION 'Locked';
  END IF;
  RETURN OLD;
END $$;
COMMIT;
