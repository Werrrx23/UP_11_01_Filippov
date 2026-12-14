-- 06_benchmark_data.sql
-- Нагрузочный набор: довести число заказов до 10 000+.
-- Использует generate_series. Выполнять после основного наполнения.
-- Данные разнообразны по датам и ключам.

SET search_path TO sc, public;

-- Генерация дополнительных клиентов (если нужно)
INSERT INTO sc.clients (full_name, phone, email)
SELECT 
    'Клиент Нагрузки ' || g,
    '+7900' || lpad((1000000 + g)::text, 7, '0'),
    'load' || g || '@test.local'
FROM generate_series(100, 300) AS g
ON CONFLICT DO NOTHING;

-- Генерация дополнительных устройств
INSERT INTO sc.devices (client_id, type_id, brand, model, serial_number, received_at)
SELECT 
    (SELECT client_id FROM sc.clients ORDER BY random() LIMIT 1),
    (1 + (random() * 4)::int),
    (ARRAY['Apple','Samsung','Xiaomi','Lenovo','ASUS','Huawei','Google'])[1 + (random()*6)::int],
    'Model-' || g,
    'LOAD-SN-' || g,
    CURRENT_DATE - (random() * 365)::int
FROM generate_series(1000, 2500) AS g;

-- Генерация 10 000+ заказов
INSERT INTO sc.orders (device_id, employee_id, status, received_date, planned_end_date, actual_end_date, notes)
SELECT 
    (SELECT device_id FROM sc.devices ORDER BY random() LIMIT 1),
    (1 + (random() * 4)::int),
    (ARRAY['принят','в_работе','завершён','отменён'])[1 + (random()*3)::int],
    CURRENT_DATE - (random() * 400)::int,
    CURRENT_DATE - (random() * 380)::int + 5,
    CASE 
        WHEN random() > 0.4 THEN CURRENT_DATE - (random() * 350)::int 
        ELSE NULL 
    END,
    'Нагрузочный заказ ' || g
FROM generate_series(1, 10000) AS g;

-- Генерация позиций для нагрузочных заказов (примерно 1–3 на заказ)
INSERT INTO sc.order_items (order_id, service_id, quantity, price_at_order)
SELECT 
    o.order_id,
    (1 + (random() * 9)::int),
    1 + (random() * 2)::int,
    (ARRAY[800,1200,1500,1800,2200,2500,2800,3200,4500,7500])[1 + (random()*9)::int]
FROM sc.orders o
WHERE o.notes LIKE 'Нагрузочный заказ %'
  AND random() < 0.85;  -- не у всех заказов есть позиции

-- Обновление статистики
ANALYZE sc.clients;
ANALYZE sc.devices;
ANALYZE sc.orders;
ANALYZE sc.order_items;
ANALYZE sc.services;
ANALYZE sc.employees;

-- Контроль объёма
SELECT 'orders' AS entity, COUNT(*) FROM sc.orders
UNION ALL
SELECT 'order_items', COUNT(*) FROM sc.order_items;
