BEGIN;
SET LOCAL enable_seqscan = on;
DROP INDEX IF EXISTS idx_bookings_employee_date, idx_bookings_workspace_date, idx_bookings_status_date;
ANALYZE bookings;

-- Планы до добавления индексов.
-- 1. Мои бронирования по дате
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, workspace_id, booking_date, status, time_slot
FROM bookings WHERE employee_id = 42 ORDER BY booking_date, id;

-- 2. Бронирования места за период
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, employee_id, booking_date, status, time_slot
FROM bookings WHERE workspace_id = 20
  AND booking_date BETWEEN DATE '2027-02-01' AND DATE '2027-02-28'
ORDER BY booking_date, id;

-- 3. Ближайшие новые бронирования
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, workspace_id, booking_date, time_slot
FROM bookings WHERE status = 'new' ORDER BY booking_date, id LIMIT 20;

CREATE INDEX idx_bookings_employee_date ON bookings (employee_id, booking_date, id);
CREATE INDEX idx_bookings_workspace_date ON bookings (workspace_id, booking_date, id);
CREATE INDEX idx_bookings_status_date ON bookings (status, booking_date, id);

-- Те же запросы после добавления индексов.
-- 1. Мои бронирования по дате
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, workspace_id, booking_date, status, time_slot
FROM bookings WHERE employee_id = 42 ORDER BY booking_date, id;

-- 2. Бронирования места за период
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, employee_id, booking_date, status, time_slot
FROM bookings WHERE workspace_id = 20
  AND booking_date BETWEEN DATE '2027-02-01' AND DATE '2027-02-28'
ORDER BY booking_date, id;

-- 3. Ближайшие новые бронирования
EXPLAIN (ANALYZE, BUFFERS)
SELECT id, workspace_id, booking_date, time_slot
FROM bookings WHERE status = 'new' ORDER BY booking_date, id LIMIT 20;
COMMIT;
