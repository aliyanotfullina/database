
-- 1. Проверка назначения лицензии

CREATE OR REPLACE FUNCTION check_license_assignment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(50);
    v_end_date DATE;
    v_quantity INTEGER;
    v_assigned_count INTEGER;
BEGIN
    SELECT ls.name, l.end_date, l.quantity
    INTO v_status, v_end_date, v_quantity
    FROM license l
    JOIN license_status ls
        ON l.license_status_id = ls.license_status_id
    WHERE l.license_id = NEW.license_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Лицензия не найдена';
    END IF;

    IF v_status <> 'Активна' THEN
        RAISE EXCEPTION 'Нельзя назначить неактивную лицензию';
    END IF;

    IF v_end_date IS NOT NULL AND v_end_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Срок действия лицензии истёк';
    END IF;

    SELECT COUNT(*)
    INTO v_assigned_count
    FROM license_assignment
    WHERE license_id = NEW.license_id
      AND return_date IS NULL;

    IF v_assigned_count >= v_quantity THEN
        RAISE EXCEPTION 'Нет свободных лицензий';
    END IF;

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_check_license_assignment
BEFORE INSERT ON license_assignment
FOR EACH ROW
EXECUTE FUNCTION check_license_assignment();


-- 2. Запись назначения лицензии в журнал аудита

CREATE OR REPLACE FUNCTION log_license_assignment()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO license_audit (license_id, action, new_values)
    VALUES (
        NEW.license_id,
        'Назначение лицензии сотруднику',
        'Сотрудник ID: ' || NEW.employee_id
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_log_license_assignment
AFTER INSERT ON license_assignment
FOR EACH ROW
EXECUTE FUNCTION log_license_assignment();


-- 3. Регистрация изменений лицензии

CREATE OR REPLACE FUNCTION log_license_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    INSERT INTO license_audit (
        license_id,
        action,
        old_values,
        new_values
    )
    VALUES (
        NEW.license_id,
        'Изменение данных лицензии',
        row_to_json(OLD)::TEXT,
        row_to_json(NEW)::TEXT
    );

    RETURN NEW;
END;
$$;

CREATE TRIGGER trg_log_license_update
AFTER UPDATE ON license
FOR EACH ROW
EXECUTE FUNCTION log_license_update();
