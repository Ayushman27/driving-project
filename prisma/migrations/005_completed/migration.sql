BEGIN;
-- Existing bills receive the same full grace period as newly completed courses.
ALTER TABLE "Bill" ADD COLUMN "paidAt" timestamptz,
 ADD COLUMN "deleteAt" timestamptz NOT NULL DEFAULT (now() + interval '120 hours');
CREATE INDEX "Bill_deleteAt_idx" ON "Bill" ("deleteAt");

-- Preserve immutable check-ins except during expiry of their completed course.
DROP TRIGGER attendance_guard ON "Attendance";
CREATE TRIGGER attendance_guard BEFORE INSERT OR UPDATE ON "Attendance"
 FOR EACH ROW EXECUTE FUNCTION check_entry();
CREATE FUNCTION guard_attendance_removal() RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
 IF current_setting('padmalaya.expiring',true) IS DISTINCT FROM OLD."enrollmentId"
 OR NOT EXISTS (SELECT 1 FROM "Bill" b JOIN "Enrollment" e ON e.id=b."enrollmentId"
   WHERE e.id=OLD."enrollmentId" AND e.status='Completed' AND b."deleteAt"<=now())
 THEN RAISE EXCEPTION 'Locked'; END IF;
 RETURN OLD;
END $$;
CREATE TRIGGER locked_history BEFORE DELETE ON "Attendance" FOR EACH ROW EXECUTE FUNCTION guard_attendance_removal();

CREATE FUNCTION purge_completed_courses() RETURNS integer LANGUAGE plpgsql SET search_path FROM CURRENT AS $$
DECLARE c record; removed integer:=0;
BEGIN
 IF NOT EXISTS(SELECT 1 FROM "Bill" WHERE "deleteAt"<=now()) THEN RETURN 0; END IF;
 PERFORM pg_advisory_xact_lock(789042);
 FOR c IN SELECT e.* FROM "Enrollment" e JOIN "Bill" b ON b."enrollmentId"=e.id
  WHERE b."deleteAt"<=now() AND e.status='Completed' FOR UPDATE OF e,b
 LOOP
  PERFORM set_config('padmalaya.expiring',c.id,true);
  DELETE FROM "Session" WHERE role='student' AND subject=c."bookingRequestId";
  DELETE FROM "AuditLog" WHERE "entityId" IN (c.id,c."bookingRequestId",c."studentId")
    OR "entityId" IN (SELECT id FROM "Attendance" WHERE "enrollmentId"=c.id);
  DELETE FROM "Attendance" WHERE "enrollmentId"=c.id;
  DELETE FROM "SlotReservation" WHERE "enrollmentId"=c.id;
  DELETE FROM "Bill" WHERE "enrollmentId"=c.id;
  DELETE FROM "Enrollment" WHERE id=c.id;
  DELETE FROM "BookingRequest" WHERE id=c."bookingRequestId";
  DELETE FROM "Student" WHERE id=c."studentId" AND NOT EXISTS
   (SELECT 1 FROM "Enrollment" WHERE "studentId"=c."studentId");
  removed:=removed+1;
 END LOOP;
 RETURN removed;
END $$;
COMMIT;
