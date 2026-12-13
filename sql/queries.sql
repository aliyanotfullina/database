-- 1. Лицензии стоимостью более 5000 рублей

SELECT *
FROM license
WHERE cost > 5000
ORDER BY cost DESC
LIMIT 10;


-- 2. Последние платежи за последние 90 дней

SELECT *
FROM license_payment
WHERE payment_date >= CURRENT_DATE - 90
ORDER BY payment_date DESC
LIMIT 10;


-- 3. Информация о лицензиях, ПО,
-- разработчиках, типах и статусах лицензий

SELECT
    l.license_id,
    s.name AS software_name,
    d.name AS developer_name,
    lt.name AS license_type,
    ls.name AS license_status,
    l.cost
FROM license l
INNER JOIN software s
    ON l.software_id = s.software_id
INNER JOIN developer d
    ON s.developer_id = d.developer_id
INNER JOIN license_type lt
    ON l.license_type_id = lt.license_type_id
INNER JOIN license_status ls
    ON l.license_status_id = ls.license_status_id;


-- 4. Назначенные лицензии с информацией
-- о сотрудниках и отделах

SELECT
    e.last_name,
    e.first_name,
    dep.name AS department,
    s.name AS software_name,
    la.assignment_date,
    la.return_date
FROM license_assignment la
INNER JOIN employee e
    ON la.employee_id = e.employee_id
INNER JOIN department dep
    ON e.department_id = dep.department_id
INNER JOIN license l
    ON la.license_id = l.license_id
INNER JOIN software s
    ON l.software_id = s.software_id;


-- 5. Лицензии, для которых отсутствуют продления

SELECT
    l.license_id,
    s.name AS software_name,
    l.end_date
FROM license l
INNER JOIN software s
    ON l.software_id = s.software_id
LEFT JOIN license_renewal lr
    ON l.license_id = lr.license_id
WHERE lr.renewal_id IS NULL;


-- 6. Количество лицензий по каждому статусу

SELECT
    ls.name AS status,
    COUNT(l.license_id) AS license_count
FROM license_status ls
INNER JOIN license l
    ON ls.license_status_id = l.license_status_id
GROUP BY ls.name
HAVING COUNT(l.license_id) > 5;


-- 7. Общая стоимость лицензий по разработчикам

SELECT
    d.name AS developer,
    SUM(l.cost) AS total_cost
FROM developer d
INNER JOIN software s
    ON d.developer_id = s.developer_id
INNER JOIN license l
    ON s.software_id = l.software_id
GROUP BY d.name
HAVING SUM(l.cost) > 5000
ORDER BY total_cost DESC;


-- 8. Лицензии со стоимостью выше средней

SELECT *
FROM license
WHERE cost > (
    SELECT AVG(cost)
    FROM license
);


-- 9. Сотрудники, которым назначена хотя бы одна лицензия

SELECT
    e.employee_id,
    e.last_name,
    e.first_name
FROM employee e
WHERE EXISTS (
    SELECT 1
    FROM license_assignment la
    WHERE la.employee_id = e.employee_id
);


-- 10. Общая сумма платежей по каждой лицензии
-- Использование CTE

WITH payment_totals AS (
    SELECT
        license_id,
        SUM(amount) AS total_payment
    FROM license_payment
    GROUP BY license_id
)
SELECT
    l.license_id,
    COALESCE(pt.total_payment, 0) AS total_payment
FROM license l
LEFT JOIN payment_totals pt
    ON l.license_id = pt.license_id
ORDER BY total_payment DESC;


-- 11. Нумерация платежей по каждой лицензии
-- Использование оконной функции

SELECT
    payment_id,
    license_id,
    amount,
    payment_date,
    ROW_NUMBER() OVER (
        PARTITION BY license_id
        ORDER BY payment_date DESC, payment_id DESC
    ) AS payment_number
FROM license_payment;


-- 12. Объединение списка сотрудников и разработчиков
-- Операция UNION

SELECT
    last_name || ' ' || first_name AS name,
    'Сотрудник' AS person_type
FROM employee

UNION

SELECT
    name,
    'Разработчик' AS person_type
FROM developer;


-- 13. Программные продукты, для которых отсутствуют лицензии
-- Операция EXCEPT

SELECT software_id
FROM software

EXCEPT

SELECT software_id
FROM license;


-- 14. Определение срока действия лицензий
-- CASE, работа со строками и датами

SELECT
    license_id,
    'Лицензия №' || license_id AS license_name,
    start_date,
    end_date,
    CASE
        WHEN end_date IS NULL
            THEN 'Без указанной даты окончания'
        WHEN end_date < CURRENT_DATE
            THEN 'Истекла'
        ELSE 'Действует'
    END AS validity
FROM license
ORDER BY start_date DESC;


-- 15. Представление с информацией об активных лицензиях

CREATE OR REPLACE VIEW v_active_licenses AS
SELECT
    l.license_id,
    s.name AS software_name,
    l.quantity,
    l.cost,
    l.start_date,
    l.end_date
FROM license l
INNER JOIN software s
    ON l.software_id = s.software_id
INNER JOIN license_status ls
    ON l.license_status_id = ls.license_status_id
WHERE ls.name = 'Активна';
