BEGIN;
CREATE OR REPLACE FUNCTION issue_course_bill(course_id text) RETURNS void LANGUAGE plpgsql AS $$
BEGIN
 INSERT INTO "Bill" ("enrollmentId","studentName","studentCode","issuedAt")
 SELECT e.id,s."fullName",s."studentCode",max(a."entryTimestamp")
 FROM "Enrollment" e JOIN "Student" s ON e."studentId"=s.id
 JOIN "Attendance" a ON a."enrollmentId"=e.id
 WHERE e.id=course_id AND e.status<>'Cancelled' AND a.status='Present'
 GROUP BY e.id,s.id HAVING count(a."entryTimestamp")=15
 ON CONFLICT ("enrollmentId") DO NOTHING;
 IF FOUND THEN
  UPDATE "Enrollment" SET status='Completed',"updatedAt"=now() WHERE id=course_id;
  -- Release upcoming reserved slots immediately so other students can book them.
  UPDATE "SlotReservation" r
  SET status='Released',"updatedAt"=now()
  FROM "TimeSlot" s
  WHERE r."enrollmentId"=course_id
    AND r.status='Reserved'
    AND s.id=r."slotId"
    AND (r."scheduledDate"||' '||s."startTime")::timestamp
        > (clock_timestamp() AT TIME ZONE 'Asia/Kolkata' + interval '5 seconds');
 END IF;
END $$;

-- Backfill: release upcoming reserved slots for courses already completed.
UPDATE "SlotReservation" r
SET status='Released',"updatedAt"=now()
FROM "Enrollment" e, "TimeSlot" s
WHERE r."enrollmentId"=e.id
  AND e.status='Completed'
  AND r.status='Reserved'
  AND s.id=r."slotId"
  AND (r."scheduledDate"||' '||s."startTime")::timestamp
      > (clock_timestamp() AT TIME ZONE 'Asia/Kolkata' + interval '5 seconds');
COMMIT;
