BEGIN;

-- 1. Отдел

CREATE TABLE department (
    department_id INTEGER GENERATED ALWAYS AS IDENTITY,
    name VARCHAR(100) CONSTRAINT nn_department_name NOT NULL,

    CONSTRAINT pk_department PRIMARY KEY (department_id),
    CONSTRAINT uq_department_name UNIQUE (name),
    CONSTRAINT ck_department_name CHECK (btrim(name) <> '')
);

-- 2. Сотрудник

CREATE TABLE employee (
    employee_id INTEGER GENERATED ALWAYS AS IDENTITY,
    department_id INTEGER CONSTRAINT nn_employee_department_id NOT NULL,
    last_name VARCHAR(100) CONSTRAINT nn_employee_last_name NOT NULL,
    first_name VARCHAR(100) CONSTRAINT nn_employee_first_name NOT NULL,
    middle_name VARCHAR(100),
    email VARCHAR(255) CONSTRAINT nn_employee_email NOT NULL,
    position VARCHAR(100),

    CONSTRAINT pk_employee PRIMARY KEY (employee_id),
    CONSTRAINT uq_employee_email UNIQUE (email),

    CONSTRAINT fk_employee_department FOREIGN KEY (department_id)
        REFERENCES department (department_id) ON DELETE RESTRICT,

    CONSTRAINT ck_employee_last_name CHECK (btrim(last_name) <> ''),
    CONSTRAINT ck_employee_first_name CHECK (btrim(first_name) <> '')
);

-- 3. Разработчик

CREATE TABLE developer (
    developer_id INTEGER GENERATED ALWAYS AS IDENTITY,
    name VARCHAR(150) CONSTRAINT nn_developer_name NOT NULL,
    country VARCHAR(100),

    CONSTRAINT pk_developer PRIMARY KEY (developer_id),
    CONSTRAINT ck_developer_name CHECK (btrim(name) <> '')
);

-- 4. Категория ПО

CREATE TABLE software_category (
    category_id INTEGER GENERATED ALWAYS AS IDENTITY,
    name VARCHAR(100) CONSTRAINT nn_software_category_name NOT NULL,

    CONSTRAINT pk_software_category PRIMARY KEY (category_id),
    CONSTRAINT uq_software_category_name UNIQUE (name),
    CONSTRAINT ck_software_category_name CHECK (btrim(name) <> '')
);

-- 5. Программное обеспечение

CREATE TABLE software (
    software_id INTEGER GENERATED ALWAYS AS IDENTITY,
    developer_id INTEGER CONSTRAINT nn_software_developer_id NOT NULL,
    category_id INTEGER CONSTRAINT nn_software_category_id NOT NULL,
    name VARCHAR(150) CONSTRAINT nn_software_name NOT NULL,
    version VARCHAR(50),

    CONSTRAINT pk_software PRIMARY KEY (software_id),

    CONSTRAINT fk_software_developer FOREIGN KEY (developer_id)
        REFERENCES developer (developer_id) ON DELETE RESTRICT,

    CONSTRAINT fk_software_category FOREIGN KEY (category_id)
        REFERENCES software_category (category_id) ON DELETE RESTRICT,

    CONSTRAINT ck_software_name CHECK (btrim(name) <> '')
);

-- 6. Тип лицензии

CREATE TABLE license_type (
    license_type_id INTEGER GENERATED ALWAYS AS IDENTITY,
    name VARCHAR(100) CONSTRAINT nn_license_type_name NOT NULL,
    description TEXT,

    CONSTRAINT pk_license_type PRIMARY KEY (license_type_id),
    CONSTRAINT uq_license_type_name UNIQUE (name),
    CONSTRAINT ck_license_type_name CHECK (btrim(name) <> '')
);

-- 7. Статус лицензии

CREATE TABLE license_status (
    license_status_id INTEGER GENERATED ALWAYS AS IDENTITY,
    name VARCHAR(50) CONSTRAINT nn_license_status_name NOT NULL,

    CONSTRAINT pk_license_status PRIMARY KEY (license_status_id),
    CONSTRAINT uq_license_status_name UNIQUE (name),
    CONSTRAINT ck_license_status_name CHECK (btrim(name) <> '')
);

-- 8. Лицензия

CREATE TABLE license (
    license_id INTEGER GENERATED ALWAYS AS IDENTITY,
    software_id INTEGER CONSTRAINT nn_license_software_id NOT NULL,
    license_type_id INTEGER CONSTRAINT nn_license_type_id NOT NULL,
    license_status_id INTEGER CONSTRAINT nn_license_status_id NOT NULL,
    quantity INTEGER CONSTRAINT nn_license_quantity NOT NULL,
    cost NUMERIC(10,2) CONSTRAINT nn_license_cost NOT NULL,
    start_date DATE CONSTRAINT nn_license_start_date NOT NULL,
    end_date DATE,

    CONSTRAINT pk_license PRIMARY KEY (license_id),

    CONSTRAINT fk_license_software FOREIGN KEY (software_id)
        REFERENCES software (software_id) ON DELETE RESTRICT,

    CONSTRAINT fk_license_type FOREIGN KEY (license_type_id)
        REFERENCES license_type (license_type_id) ON DELETE RESTRICT,

    CONSTRAINT fk_license_status FOREIGN KEY (license_status_id)
        REFERENCES license_status (license_status_id) ON DELETE RESTRICT,

    CONSTRAINT ck_license_quantity CHECK (quantity > 0),
    CONSTRAINT ck_license_cost CHECK (cost >= 0),
    CONSTRAINT ck_license_dates CHECK (
        end_date IS NULL OR end_date > start_date
    )
);

-- 9. Назначение лицензии

CREATE TABLE license_assignment (
    assignment_id INTEGER GENERATED ALWAYS AS IDENTITY,
    license_id INTEGER CONSTRAINT nn_assignment_license_id NOT NULL,
    employee_id INTEGER CONSTRAINT nn_assignment_employee_id NOT NULL,
    assignment_date DATE NOT NULL DEFAULT CURRENT_DATE,
    return_date DATE,

    CONSTRAINT pk_license_assignment PRIMARY KEY (assignment_id),
    CONSTRAINT uq_license_employee UNIQUE (license_id, employee_id),

    CONSTRAINT fk_assignment_license FOREIGN KEY (license_id)
        REFERENCES license (license_id) ON DELETE RESTRICT,

    CONSTRAINT fk_assignment_employee FOREIGN KEY (employee_id)
        REFERENCES employee (employee_id) ON DELETE RESTRICT,

    CONSTRAINT ck_assignment_dates CHECK (
        return_date IS NULL OR return_date >= assignment_date
    )
);

-- 10. Ключ лицензии

CREATE TABLE license_key (
    key_id INTEGER GENERATED ALWAYS AS IDENTITY,
    license_id INTEGER CONSTRAINT nn_license_key_license_id NOT NULL,
    license_key VARCHAR(255) CONSTRAINT nn_license_key_value NOT NULL,

    CONSTRAINT pk_license_key PRIMARY KEY (key_id),
    CONSTRAINT uq_license_key UNIQUE (license_key),

    CONSTRAINT fk_license_key_license FOREIGN KEY (license_id)
        REFERENCES license (license_id) ON DELETE RESTRICT,

    CONSTRAINT ck_license_key_value CHECK (btrim(license_key) <> '')
);

-- 11. Платёж

CREATE TABLE license_payment (
    payment_id INTEGER GENERATED ALWAYS AS IDENTITY,
    license_id INTEGER CONSTRAINT nn_payment_license_id NOT NULL,
    amount NUMERIC(10,2) CONSTRAINT nn_payment_amount NOT NULL,
    payment_date DATE NOT NULL DEFAULT CURRENT_DATE,

    CONSTRAINT pk_license_payment PRIMARY KEY (payment_id),

    CONSTRAINT fk_payment_license FOREIGN KEY (license_id)
        REFERENCES license (license_id) ON DELETE RESTRICT,

    CONSTRAINT ck_payment_amount CHECK (amount > 0)
);

-- 12. Продление лицензии

CREATE TABLE license_renewal (
    renewal_id INTEGER GENERATED ALWAYS AS IDENTITY,
    license_id INTEGER CONSTRAINT nn_renewal_license_id NOT NULL,
    old_end_date DATE CONSTRAINT nn_renewal_old_date NOT NULL,
    new_end_date DATE CONSTRAINT nn_renewal_new_date NOT NULL,
    renewal_cost NUMERIC(10,2) CONSTRAINT nn_renewal_cost NOT NULL,

    CONSTRAINT pk_license_renewal PRIMARY KEY (renewal_id),

    CONSTRAINT fk_renewal_license FOREIGN KEY (license_id)
        REFERENCES license (license_id) ON DELETE RESTRICT,

    CONSTRAINT ck_renewal_dates CHECK (new_end_date > old_end_date),
    CONSTRAINT ck_renewal_cost CHECK (renewal_cost >= 0)
);

-- 13. Журнал изменений

CREATE TABLE license_audit (
    change_id INTEGER GENERATED ALWAYS AS IDENTITY,
    license_id INTEGER CONSTRAINT nn_audit_license_id NOT NULL,
    action VARCHAR(100) CONSTRAINT nn_audit_action NOT NULL,
    old_values TEXT,
    new_values TEXT,
    change_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_license_audit PRIMARY KEY (change_id),

    CONSTRAINT fk_audit_license FOREIGN KEY (license_id)
        REFERENCES license (license_id) ON DELETE RESTRICT,

    CONSTRAINT ck_audit_action CHECK (btrim(action) <> '')
);

COMMIT;