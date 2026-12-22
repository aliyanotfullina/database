
BEGIN;

DO $$
DECLARE
    v_license_id INTEGER;
    v_employee_id INTEGER;
    v_inactive_license_id INTEGER;
    v_audit_count INTEGER;
    v_rejected BOOLEAN;
    v_error TEXT;
BEGIN

    -- 1. Поиск активной лицензии и свободного сотрудника

    SELECT l.license_id, e.employee_id
    INTO v_license_id, v_employee_id
    FROM license l
    JOIN license_status ls
        ON ls.license_status_id = l.license_status_id
    CROSS JOIN employee e
    WHERE ls.name = 'Активна'
      AND (l.end_date IS NULL OR l.end_date >= CURRENT_DATE)
      AND l.start_date < CURRENT_DATE
      AND NOT EXISTS (
          SELECT 1
          FROM license_assignment la
          WHERE la.license_id = l.license_id
            AND la.employee_id = e.employee_id
      )
      AND (
          SELECT COUNT(*)
          FROM license_assignment la
          WHERE la.license_id = l.license_id
            AND la.return_date IS NULL
      ) < l.quantity
    LIMIT 1;

    IF v_license_id IS NULL THEN
        RAISE EXCEPTION 'Не найдена подходящая лицензия';
    END IF;

    -- 2. Успешное назначение лицензии

    INSERT INTO license_assignment (license_id, employee_id)
    VALUES (v_license_id, v_employee_id);

    RAISE NOTICE 'Тест 1: назначение лицензии успешно выполнено';

    -- 3. Проверка записи назначения в журнал аудита

    SELECT COUNT(*)
    INTO v_audit_count
    FROM license_audit
    WHERE license_id = v_license_id
      AND action = 'Назначение лицензии сотруднику'
      AND new_values = 'Сотрудник ID: ' || v_employee_id;

    IF v_audit_count = 0 THEN
        RAISE EXCEPTION 'Тест 2 не пройден: запись отсутствует';
    END IF;

    RAISE NOTICE 'Тест 2: назначение записано в журнал аудита';

    -- 4. Проверка регистрации изменения лицензии

    UPDATE license
    SET cost = cost + 1
    WHERE license_id = v_license_id;

    SELECT COUNT(*)
    INTO v_audit_count
    FROM license_audit
    WHERE license_id = v_license_id
      AND action = 'Изменение данных лицензии'
      AND old_values IS NOT NULL
      AND new_values IS NOT NULL;

    IF v_audit_count = 0 THEN
        RAISE EXCEPTION 'Тест 3 не пройден: изменение не записано';
    END IF;

    RAISE NOTICE 'Тест 3: изменение лицензии записано в журнал';

    -- 5. Проверка отклонения неактивной лицензии

    SELECT l.license_id
    INTO v_inactive_license_id
    FROM license l
    JOIN license_status ls
        ON ls.license_status_id = l.license_status_id
    WHERE ls.name <> 'Активна'
    LIMIT 1;

    IF v_inactive_license_id IS NULL THEN
        RAISE EXCEPTION 'Не найдена неактивная лицензия';
    END IF;

    v_rejected := FALSE;

    BEGIN
        INSERT INTO license_assignment (license_id, employee_id)
        VALUES (v_inactive_license_id, v_employee_id);

    EXCEPTION WHEN OTHERS THEN
        v_rejected := TRUE;
        v_error := SQLERRM;
    END;

    IF v_rejected THEN
        RAISE NOTICE 'Тест 4: назначение неактивной лицензии отклонено';
    ELSE
        RAISE EXCEPTION 'Тест 4 не пройден: неактивная лицензия назначена';
    END IF;

    -- 6. Проверка отклонения просроченной лицензии

    UPDATE license
    SET end_date = CURRENT_DATE - 1
    WHERE license_id = v_license_id;

    v_rejected := FALSE;

    BEGIN
        INSERT INTO license_assignment (license_id, employee_id)
        VALUES (v_license_id, v_employee_id);

    EXCEPTION WHEN OTHERS THEN
        v_rejected := TRUE;
        v_error := SQLERRM;
    END;

    IF v_rejected THEN
        RAISE NOTICE
            'Тест 5: назначение просроченной лицензии отклонено: %',
            v_error;
    ELSE
        RAISE EXCEPTION
            'Тест 5 не пройден: просроченная лицензия назначена';
    END IF;

END;
$$;

ROLLBACK;
