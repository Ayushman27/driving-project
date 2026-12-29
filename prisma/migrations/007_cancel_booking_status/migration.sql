BEGIN;
-- Keep BookingRequest status aligned with cancelled enrollments.
UPDATE "BookingRequest" b
SET status='Cancelled',"updatedAt"=now()
FROM "Enrollment" e
WHERE e."bookingRequestId"=b.id
  AND e.status='Cancelled'
  AND b.status='Approved';

-- Release any unstarted reserved slots still held by cancelled enrollments.
UPDATE "SlotReservation" r
SET status='Released',"updatedAt"=now()
FROM "Enrollment" e, "TimeSlot" s
WHERE r."enrollmentId"=e.id
  AND e.status='Cancelled'
  AND r.status='Reserved'
  AND s.id=r."slotId"
  AND (r."scheduledDate"||' '||s."startTime")::timestamp
      > (clock_timestamp() AT TIME ZONE 'Asia/Kolkata' + interval '5 seconds');
COMMIT;
