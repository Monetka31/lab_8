-- Примеры для маршрутов из лабораторной №7.
-- Временные записи откатываются в конце, исходные данные остаются на месте.
BEGIN;
CREATE TEMP TABLE demo_booking ON COMMIT DROP AS
WITH added AS (
    -- POST /api/bookings
    INSERT INTO bookings (workspace_id, employee_id, booking_date, time_slot)
    VALUES (4, 2, '2026-12-03', 'morning')
    RETURNING id, workspace_id, employee_id, booking_date, status, time_slot
)
SELECT * FROM added;
SELECT * FROM demo_booking;

-- GET /api/bookings?status=confirmed&workspace_id=1
SELECT id, workspace_id, employee_id, booking_date, status, time_slot
FROM bookings WHERE status = 'confirmed' AND workspace_id = 1
ORDER BY booking_date, id;

-- GET /api/bookings/1: место и сотрудник обязательны, зона может отсутствовать.
SELECT b.id, b.booking_date, b.status, b.time_slot,
       e.name AS employee, w.title AS workspace, z.title AS zone
FROM bookings b
JOIN employees e ON e.id = b.employee_id
JOIN workspaces w ON w.id = b.workspace_id
LEFT JOIN office_zones z ON z.id = w.zone_id
WHERE b.id = 1;

-- N:M: все места с монитором.
SELECT w.id, w.title, e.title AS equipment
FROM workspaces w
JOIN workspace_equipment we ON we.workspace_id = w.id
JOIN equipment e ON e.id = we.equipment_id
WHERE e.title = 'Монитор 27"'
ORDER BY w.id;

-- Отчёт по местам. LEFT JOIN сохраняет места без бронирований.
SELECT w.id, w.title, count(b.id) AS total,
       count(b.id) FILTER (WHERE b.status = 'confirmed') AS confirmed
FROM workspaces w LEFT JOIN bookings b ON b.workspace_id = w.id
GROUP BY w.id, w.title ORDER BY w.id;

-- PATCH /api/bookings/{id}
UPDATE bookings SET status = 'confirmed'
WHERE id = (SELECT id FROM demo_booking) RETURNING id, status;

-- PUT /api/bookings/{id}
UPDATE bookings
SET workspace_id = 4, employee_id = 3, booking_date = '2026-12-04',
    status = 'new', time_slot = 'afternoon'
WHERE id = (SELECT id FROM demo_booking)
RETURNING id, workspace_id, employee_id, booking_date, status, time_slot;

-- DELETE /api/bookings/{id}
DELETE FROM bookings WHERE id = (SELECT id FROM demo_booking) RETURNING id;
SELECT count(*) AS remaining FROM bookings WHERE id = (SELECT id FROM demo_booking);

-- GET /api/workspaces и GET /api/workspaces/1
SELECT id, title, location, description FROM workspaces ORDER BY id;
SELECT id, title, location, description FROM workspaces WHERE id = 1;

-- POST, PATCH, PUT, DELETE /api/workspaces
INSERT INTO workspaces (title, location) VALUES ('Тестовый стол CRUD', '1 этаж')
RETURNING id, title, location, description;
UPDATE workspaces SET description = 'Стол у окна' WHERE title = 'Тестовый стол CRUD'
RETURNING id, description;
UPDATE workspaces SET title = 'Тестовый стол CRUD', location = '2 этаж', description = NULL
WHERE title = 'Тестовый стол CRUD' RETURNING id, title, location, description;
DELETE FROM workspaces WHERE title = 'Тестовый стол CRUD' RETURNING id;

-- GET /api/employees?department=it и GET /api/employees/1
SELECT id, name, email, department FROM employees WHERE department = 'it' ORDER BY id;
SELECT id, name, email, department FROM employees WHERE id = 1;

-- POST, PATCH, PUT, DELETE /api/employees
INSERT INTO employees (name, email, department) VALUES ('Тестовый сотрудник', 'crud@example.com', 'it')
RETURNING id, name, email, department;
UPDATE employees SET department = 'sales' WHERE email = 'crud@example.com'
RETURNING id, department;
UPDATE employees SET name = 'Проверка CRUD', email = 'crud@example.com', department = 'hr'
WHERE email = 'crud@example.com' RETURNING id, name, email, department;
DELETE FROM employees WHERE email = 'crud@example.com' RETURNING id;
ROLLBACK;

-- Дополнительное задание: представление для офис-менеджера.
CREATE OR REPLACE VIEW workspace_booking_summary AS
SELECT w.id AS workspace_id, w.title, count(b.id) AS total,
       count(b.id) FILTER (WHERE b.status = 'confirmed') AS confirmed
FROM workspaces w LEFT JOIN bookings b ON b.workspace_id = w.id
GROUP BY w.id, w.title;

SELECT * FROM workspace_booking_summary ORDER BY workspace_id;
