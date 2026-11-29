-- Ожидаемые ошибки перехватываются по SQLSTATE и выводятся как NOTICE.
-- Неожиданная ошибка останавливает скрипт.
BEGIN;
DO $$
DECLARE
    test record;
    actual_state text;
BEGIN
    FOR test IN SELECT * FROM (VALUES
        ('FOREIGN KEY', '23503', $sql$INSERT INTO bookings (workspace_id, employee_id, booking_date) VALUES (-1, 1, '2026-12-01')$sql$),
        ('NOT NULL', '23502', $sql$INSERT INTO bookings (workspace_id, employee_id, booking_date) VALUES (1, 1, NULL)$sql$),
        ('CHECK', '23514', $sql$INSERT INTO bookings (workspace_id, employee_id, booking_date, status) VALUES (1, 1, '2026-12-01', 'done')$sql$),
        ('UNIQUE email', '23505', $sql$INSERT INTO employees (name, email, department) VALUES ('Проверка', 'ivanov@example.com', 'it')$sql$),
        ('1:1', '23505', $sql$INSERT INTO employee_profiles (employee_id) VALUES (1)$sql$),
        ('N:M', '23505', $sql$INSERT INTO workspace_equipment VALUES (1, 1)$sql$),
        ('RESTRICT рабочего места', '23503', $sql$DELETE FROM workspaces WHERE id = 1$sql$),
        ('RESTRICT сотрудника', '23503', $sql$DELETE FROM employees WHERE id = 1$sql$),
        ('Пересечение интервалов', '23P01', $sql$INSERT INTO bookings (workspace_id, employee_id, booking_date) VALUES (1, 2, '2026-10-01')$sql$)
    ) AS checks(label, expected_state, statement)
    LOOP
        BEGIN
            EXECUTE test.statement;
            RAISE EXCEPTION '%: ожидалась ошибка %', test.label, test.expected_state;
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS actual_state = RETURNED_SQLSTATE;
            IF actual_state <> test.expected_state THEN RAISE; END IF;
            RAISE NOTICE '%: ожидаемая ошибка %', test.label, actual_state;
        END;
    END LOOP;

    DELETE FROM employees WHERE id = 7;
    IF EXISTS (SELECT FROM employee_profiles WHERE employee_id = 7) THEN
        RAISE EXCEPTION 'Профиль не удалился';
    END IF;
    RAISE NOTICE 'CASCADE: профиль удалился вместе с сотрудником';

    DELETE FROM equipment WHERE id = 1;
    IF EXISTS (SELECT FROM workspace_equipment WHERE equipment_id = 1) THEN
        RAISE EXCEPTION 'Связи оборудования не удалились';
    END IF;
    RAISE NOTICE 'CASCADE: удалились связи оборудования';

    DELETE FROM workspaces WHERE id = 4;
    IF EXISTS (SELECT FROM workspace_equipment WHERE workspace_id = 4) THEN
        RAISE EXCEPTION 'Связи рабочего места не удалились';
    END IF;
    RAISE NOTICE 'CASCADE: удалились связи рабочего места';

    DELETE FROM office_zones WHERE id = 2;
    IF NOT EXISTS (SELECT FROM workspaces WHERE id = 1 AND zone_id IS NULL) THEN
        RAISE EXCEPTION 'Зона рабочего места не сброшена';
    END IF;
    RAISE NOTICE 'SET NULL: место осталось без зоны';

    INSERT INTO bookings (workspace_id, employee_id, booking_date, time_slot)
    VALUES (1, 2, '2026-10-01', 'afternoon'), (1, 2, '2026-10-15', 'full_day');
    RAISE NOTICE 'Свободная половина дня и слот отменённой брони доступны';
END $$;
ROLLBACK;
