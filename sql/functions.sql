CREATE OR REPLACE FUNCTION calculate_license_total(
    p_license_id INTEGER
)
RETURNS NUMERIC(10,2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_total NUMERIC(10,2);
BEGIN
    SELECT cost * quantity
    INTO v_total
    FROM license
    WHERE license_id = p_license_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Лицензия с ID % не найдена', p_license_id;
    END IF;

    RETURN v_total;
END;
$$;

CREATE OR REPLACE FUNCTION get_payments_report(
    p_date_from DATE,
    p_date_to DATE
)
RETURNS TABLE (
    license_id INTEGER,
    software_name VARCHAR(150),
    total_amount NUMERIC,
    payment_count BIGINT
)
LANGUAGE plpgsql
AS $$
BEGIN
    IF p_date_from > p_date_to THEN
        RAISE EXCEPTION 'Начальная дата не может быть позже конечной';
    END IF;

    RETURN QUERY
    SELECT
        l.license_id,
        s.name,
        SUM(lp.amount),
        COUNT(lp.payment_id)
    FROM license_payment lp
    JOIN license l
        ON lp.license_id = l.license_id
    JOIN software s
        ON l.software_id = s.software_id
    WHERE lp.payment_date BETWEEN p_date_from AND p_date_to
    GROUP BY l.license_id, s.name
    ORDER BY l.license_id;
END;
$$;

CREATE OR REPLACE FUNCTION assign_license(
    p_license_id INTEGER,
    p_employee_id INTEGER
)
RETURNS INTEGER
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(50);
    v_end_date DATE;
    v_quantity INTEGER;
    v_assigned_count INTEGER;
    v_assignment_id INTEGER;
BEGIN
    SELECT ls.name, l.end_date, l.quantity
    INTO v_status, v_end_date, v_quantity
    FROM license l
    JOIN license_status ls
        ON l.license_status_id = ls.license_status_id
    WHERE l.license_id = p_license_id
    FOR UPDATE OF l;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Лицензия с ID % не найдена', p_license_id;
    END IF;

    IF v_status <> 'Активна' THEN
        RAISE EXCEPTION 'Нельзя назначить неактивную лицензию';
    END IF;

    IF v_end_date IS NOT NULL AND v_end_date < CURRENT_DATE THEN
        RAISE EXCEPTION 'Срок действия лицензии истёк';
    END IF;

    IF NOT EXISTS (
        SELECT 1
        FROM employee
        WHERE employee_id = p_employee_id
    ) THEN
        RAISE EXCEPTION 'Сотрудник не найден';
    END IF;

    IF EXISTS (
        SELECT 1
        FROM license_assignment
        WHERE license_id = p_license_id
          AND employee_id = p_employee_id
    ) THEN
        RAISE EXCEPTION 'Лицензия уже назначалась этому сотруднику';
    END IF;

    SELECT COUNT(*)
    INTO v_assigned_count
    FROM license_assignment
    WHERE license_id = p_license_id
      AND return_date IS NULL;

    IF v_assigned_count >= v_quantity THEN
        RAISE EXCEPTION 'Нет свободных лицензий';
    END IF;

    INSERT INTO license_assignment (
        license_id,
        employee_id,
        assignment_date
    )
    VALUES (
        p_license_id,
        p_employee_id,
        CURRENT_DATE
    )
    RETURNING assignment_id INTO v_assignment_id;

    RETURN v_assignment_id;
END;
$$;