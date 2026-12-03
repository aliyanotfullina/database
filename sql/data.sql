
BEGIN;

-- 1. Отделы (5 записей)

INSERT INTO department (name)
VALUES
('Администрация'),
('Бухгалтерия'),
('Отдел разработки'),
('Отдел информационных технологий'),
('Отдел маркетинга');


-- 2. Сотрудники (50 записей)

INSERT INTO employee
(department_id, last_name, first_name, middle_name, email, position)
SELECT
    ((n - 1) % 5) + 1,
    (ARRAY['Иванов','Петров','Сидоров','Смирнова','Кузнецова',
           'Попов','Васильева','Соколов','Михайлова','Новиков'])
           [((n - 1) % 10) + 1],
    (ARRAY['Александр','Мария','Дмитрий','Анна','Иван',
           'Елена','Максим','Ольга','Артём','Наталья'])
           [((n - 1) % 10) + 1],
    CASE WHEN n % 4 = 0 THEN NULL ELSE 'Сергеевич' END,
    'employee' || n || '@company.ru',
    (ARRAY['Специалист','Менеджер','Аналитик','Разработчик','Администратор'])
           [((n - 1) % 5) + 1]
FROM generate_series(1, 50) AS n;


-- 3. Разработчики (10 записей)

INSERT INTO developer (name, country)
VALUES
('Microsoft', 'США'),
('Adobe', 'США'),
('Google', 'США'),
('Oracle', 'США'),
('JetBrains', 'Чехия'),
('Autodesk', 'США'),
('Kaspersky', 'Россия'),
('1С', 'Россия'),
('Corel', 'Канада'),
('Apple', 'США');


-- 4. Категории ПО (5 записей)

INSERT INTO software_category (name)
VALUES
('Офисное ПО'),
('Графические редакторы'),
('Антивирусы'),
('Средства разработки'),
('Системное ПО');


-- 5. Программное обеспечение (40 записей)

INSERT INTO software
(developer_id, category_id, name, version)
SELECT
    ((n - 1) % 10) + 1,
    ((n - 1) % 5) + 1,
    (ARRAY[
        'Office Suite', 'Visual Studio', 'Photoshop',
        'Antivirus Pro', 'Database Manager',
        'Graphic Studio', 'Development Kit',
        'System Manager', 'Cloud Office', 'Security Center'
    ])[((n - 1) % 10) + 1] || ' ' || n,
    '202' || ((n - 1) % 5 + 1) || '.0'
FROM generate_series(1, 40) AS n;


-- 6. Типы лицензий (5 записей)

INSERT INTO license_type (name, description)
VALUES
('Коммерческая', 'Лицензия для коммерческого использования'),
('Подписка', 'Лицензия с регулярной оплатой'),
('Бесплатная', 'Бесплатное использование программного продукта'),
('Корпоративная', 'Лицензия для организаций'),
('Пробная', 'Ограниченный пробный период');


-- 7. Статусы лицензий (5 записей)

INSERT INTO license_status (name)
VALUES
('Активна'),
('Истекла'),
('Приостановлена'),
('Ожидает активации'),
('Отменена');


-- 8. Лицензии (50 записей)

INSERT INTO license
(software_id, license_type_id, license_status_id,
 quantity, cost, start_date, end_date)
SELECT
    ((n - 1) % 40) + 1,
    ((n - 1) % 5) + 1,
    ((n - 1) % 5) + 1,
    3,
    (1000 + n * 250)::NUMERIC(10,2),
    CURRENT_DATE - (n * 5),
    CASE
        WHEN n % 10 = 0 THEN NULL
        ELSE CURRENT_DATE - (n * 5) + 365
    END
FROM generate_series(1, 50) AS n;


-- 9. Назначения лицензий (150 записей)

INSERT INTO license_assignment
(license_id, employee_id, assignment_date, return_date)
SELECT
    ((n - 1) / 3) + 1,
    ((n - 1) % 50) + 1,
    CURRENT_DATE - (n % 100),
    CASE
        WHEN n % 4 = 0 THEN CURRENT_DATE - (n % 100) + 30
        ELSE NULL
    END
FROM generate_series(1, 150) AS n;


-- 10. Ключи лицензий (50 записей)

INSERT INTO license_key (license_id, license_key)
SELECT
    n,
    'LIC-' || LPAD(n::TEXT, 5, '0') || '-COMPANY-2026'
FROM generate_series(1, 50) AS n;


-- 11. Платежи (100 записей)

INSERT INTO license_payment (license_id, amount, payment_date)
SELECT
    ((n - 1) % 50) + 1,
    (500 + n * 100)::NUMERIC(10,2),
    CURRENT_DATE - (n % 180)
FROM generate_series(1, 100) AS n;


-- 12. Продления лицензий (30 записей)

INSERT INTO license_renewal
(license_id, old_end_date, new_end_date, renewal_cost)
SELECT
    n,
    CURRENT_DATE + 365,
    CURRENT_DATE + 730,
    (1000 + n * 150)::NUMERIC(10,2)
FROM generate_series(1, 30) AS n;


-- 13. Журнал изменений (50 записей)

INSERT INTO license_audit
(license_id, action, old_values, new_values)
SELECT
    n,
    (ARRAY[
        'Создание лицензии',
        'Изменение статуса',
        'Назначение сотруднику',
        'Обновление данных',
        'Проверка лицензии'
    ])[((n - 1) % 5) + 1],
    CASE
        WHEN n % 3 = 0 THEN NULL
        ELSE 'Предыдущее состояние лицензии'
    END,
    'Новое состояние лицензии'
FROM generate_series(1, 50) AS n;


COMMIT;
