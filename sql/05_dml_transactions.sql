-- 05_dml_transactions.sql
-- D01–D04: изменение данных и транзакции.
-- Выполнять на основном наборе. Тестовые записи не должны разрушать демонстрационные данные.

SET search_path TO sc, public;

-- ------------------------------------------------------------
-- D01: Создать заказ и связанные позиции услуг в одной транзакции с COMMIT.
-- ------------------------------------------------------------
BEGIN;

-- Новый тестовый заказ (устройство 31, сотрудник 1)
INSERT INTO sc.orders (device_id, employee_id, status, received_date, planned_end_date, notes)
VALUES (31, 1, 'принят', CURRENT_DATE, CURRENT_DATE + 3, 'Тестовый заказ D01')
RETURNING order_id;

-- Предположим, что вернулся order_id = 61 (в реальности смотрите RETURNING)
-- Для воспроизводимости используем переменную через DO или просто подставляем после проверки.
-- В реальном запуске замените 61 на фактический id из RETURNING.

INSERT INTO sc.order_items (order_id, service_id, quantity, price_at_order)
VALUES 
    (currval('sc.orders_order_id_seq'), 8, 1, 800.00),  -- Диагностика
    (currval('sc.orders_order_id_seq'), 2, 1, 2200.00); -- Замена батареи

COMMIT;

-- Проверка
SELECT o.order_id, o.status, oi.service_id, oi.quantity, oi.price_at_order
FROM sc.orders o
JOIN sc.order_items oi ON oi.order_id = o.order_id
WHERE o.notes = 'Тестовый заказ D01';


-- ------------------------------------------------------------
-- D02: Изменить статус заказа и связанные с завершением поля.
-- ------------------------------------------------------------
BEGIN;

UPDATE sc.orders
SET status = 'завершён',
    actual_end_date = CURRENT_DATE,
    notes = COALESCE(notes, '') || ' | Завершён в рамках D02'
WHERE notes = 'Тестовый заказ D01'
  AND status = 'принят';

COMMIT;

-- Проверка
SELECT order_id, status, actual_end_date, notes
FROM sc.orders
WHERE notes LIKE '%Тестовый заказ D01%';


-- ------------------------------------------------------------
-- D03: Удалить специально добавленную тестовую запись с соблюдением ссылочной целостности.
-- Сначала удаляем позиции (CASCADE уже настроен), затем заказ.
-- ------------------------------------------------------------
BEGIN;

-- Удаление заказа (позиции удалятся каскадно благодаря ON DELETE CASCADE)
DELETE FROM sc.orders
WHERE notes LIKE '%Тестовый заказ D01%';

COMMIT;

-- Проверка (должно быть 0 строк)
SELECT COUNT(*) AS remaining_test_orders
FROM sc.orders
WHERE notes LIKE '%Тестовый заказ D01%';


-- ------------------------------------------------------------
-- D04: Выполнить изменение в транзакции с ROLLBACK и подтвердить, что исходные данные сохранены.
-- ------------------------------------------------------------
-- Сначала запомним текущий статус одного из заказов
-- (для демонстрации берём заказ с id = 1)

BEGIN;

UPDATE sc.orders
SET status = 'отменён',
    notes = 'Временное изменение для D04'
WHERE order_id = 1;

-- Проверяем внутри транзакции, что изменение видно
SELECT order_id, status, notes FROM sc.orders WHERE order_id = 1;

ROLLBACK;

-- После ROLLBACK данные должны вернуться к исходному состоянию
SELECT order_id, status, notes FROM sc.orders WHERE order_id = 1;
-- Ожидается: status = 'завершён' (или исходный), notes без текста D04
