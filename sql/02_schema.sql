-- 02_schema.sql
-- Создание схемы, таблиц, ограничений и индексов первичных ключей
-- для базы данных сервисного центра «ГаджетМастер».
-- Выполнять после подключения к gadgetmaster_db.

-- Пользовательская схема
CREATE SCHEMA IF NOT EXISTS sc;
SET search_path TO sc, public;

-- ------------------------------------------------------------
-- 1. Типы устройств (справочник)
-- ------------------------------------------------------------
CREATE TABLE sc.device_types (
    type_id         SERIAL PRIMARY KEY,
    type_name       VARCHAR(50) NOT NULL UNIQUE,
    description     TEXT
);

COMMENT ON TABLE sc.device_types IS 'Справочник типов устройств (телефон, ноутбук и т.д.)';

-- ------------------------------------------------------------
-- 2. Клиенты
-- ------------------------------------------------------------
CREATE TABLE sc.clients (
    client_id       SERIAL PRIMARY KEY,
    full_name       VARCHAR(150) NOT NULL,
    phone           VARCHAR(20) NOT NULL,
    email           VARCHAR(100),
    created_at      TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT chk_phone_format CHECK (phone ~ '^\+?[0-9\-\(\)\s]{10,20}$')
);

CREATE UNIQUE INDEX uq_clients_phone ON sc.clients (phone);

COMMENT ON TABLE sc.clients IS 'Клиенты сервисного центра';

-- ------------------------------------------------------------
-- 3. Устройства клиентов
-- ------------------------------------------------------------
CREATE TABLE sc.devices (
    device_id       SERIAL PRIMARY KEY,
    client_id       INTEGER NOT NULL REFERENCES sc.clients(client_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    type_id         INTEGER NOT NULL REFERENCES sc.device_types(type_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    brand           VARCHAR(50) NOT NULL,
    model           VARCHAR(80) NOT NULL,
    serial_number   VARCHAR(100),
    received_at     DATE NOT NULL DEFAULT CURRENT_DATE,
    CONSTRAINT uq_serial UNIQUE (serial_number)
);

COMMENT ON TABLE sc.devices IS 'Конкретные устройства, принадлежащие клиентам';

-- ------------------------------------------------------------
-- 4. Сотрудники
-- ------------------------------------------------------------
CREATE TABLE sc.employees (
    employee_id     SERIAL PRIMARY KEY,
    full_name       VARCHAR(150) NOT NULL,
    position        VARCHAR(80) NOT NULL,
    phone           VARCHAR(20),
    hire_date       DATE NOT NULL DEFAULT CURRENT_DATE,
    is_active       BOOLEAN NOT NULL DEFAULT TRUE
);

COMMENT ON TABLE sc.employees IS 'Сотрудники сервисного центра';

-- ------------------------------------------------------------
-- 5. Каталог услуг
-- ------------------------------------------------------------
CREATE TABLE sc.services (
    service_id      SERIAL PRIMARY KEY,
    service_name    VARCHAR(120) NOT NULL UNIQUE,
    description     TEXT,
    price           NUMERIC(10,2) NOT NULL,
    duration_min    INTEGER,
    CONSTRAINT chk_price_positive CHECK (price >= 0),
    CONSTRAINT chk_duration_positive CHECK (duration_min IS NULL OR duration_min > 0)
);

COMMENT ON TABLE sc.services IS 'Каталог услуг с актуальной стоимостью';

-- ------------------------------------------------------------
-- 6. Заказы на ремонт
-- ------------------------------------------------------------
CREATE TABLE sc.orders (
    order_id            SERIAL PRIMARY KEY,
    device_id           INTEGER NOT NULL REFERENCES sc.devices(device_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    employee_id         INTEGER REFERENCES sc.employees(employee_id) ON DELETE SET NULL ON UPDATE CASCADE,
    status              VARCHAR(20) NOT NULL DEFAULT 'принят',
    received_date       DATE NOT NULL DEFAULT CURRENT_DATE,
    planned_end_date    DATE,
    actual_end_date     DATE,
    notes               TEXT,
    CONSTRAINT chk_status CHECK (status IN ('принят', 'в_работе', 'завершён', 'отменён')),
    CONSTRAINT chk_planned_after_received CHECK (planned_end_date IS NULL OR planned_end_date >= received_date),
    CONSTRAINT chk_actual_when_finished CHECK (
        (status = 'завершён' AND actual_end_date IS NOT NULL) OR
        (status <> 'завершён' AND actual_end_date IS NULL)
    )
);

COMMENT ON TABLE sc.orders IS 'Заказы на ремонт устройств';

-- ------------------------------------------------------------
-- 7. Позиции заказа (связь M:N заказов и услуг)
-- ------------------------------------------------------------
CREATE TABLE sc.order_items (
    item_id         SERIAL PRIMARY KEY,
    order_id        INTEGER NOT NULL REFERENCES sc.orders(order_id) ON DELETE CASCADE ON UPDATE CASCADE,
    service_id      INTEGER NOT NULL REFERENCES sc.services(service_id) ON DELETE RESTRICT ON UPDATE CASCADE,
    quantity        INTEGER NOT NULL DEFAULT 1,
    price_at_order  NUMERIC(10,2) NOT NULL,
    CONSTRAINT chk_quantity_positive CHECK (quantity > 0),
    CONSTRAINT chk_price_at_order_nonneg CHECK (price_at_order >= 0),
    CONSTRAINT uq_order_service UNIQUE (order_id, service_id)
);

COMMENT ON TABLE sc.order_items IS 'Позиции заказа: услуги, включённые в заказ, с количеством и ценой на момент оформления';

-- Дополнительные комментарии к столбцам
COMMENT ON COLUMN sc.orders.status IS 'Статус: принят, в_работе, завершён, отменён';
COMMENT ON COLUMN sc.order_items.price_at_order IS 'Стоимость услуги на момент оформления заказа (фиксируется)';
