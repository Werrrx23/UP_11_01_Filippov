-- 04_queries.sql
-- Обязательные запросы Q01–Q10 для сервисного центра «ГаджетМастер».
-- Каждый запрос сопровождается комментарием о назначении.

SET search_path TO sc, public;

-- ------------------------------------------------------------
-- Q01: Получить активные заказы за заданный период с сортировкой по дате.
-- Активные = статусы «принят» и «в_работе».
-- ------------------------------------------------------------
-- Назначение: список текущих заказов за последние 30 дней для контроля загрузки.
SELECT 
    o.order_id,
    o.received_date,
    o.status,
    o.planned_end_date,
    d.brand || ' ' || d.model AS device,
    e.full_name AS employee
FROM sc.orders o
JOIN sc.devices d ON d.device_id = o.device_id
LEFT JOIN sc.employees e ON e.employee_id = o.employee_id
WHERE o.status IN ('принят', 'в_работе')
  AND o.received_date >= CURRENT_DATE - INTERVAL '30 days'
ORDER BY o.received_date DESC;


-- ------------------------------------------------------------
-- Q02: Найти клиента или устройство по части наименования/имени.
-- ------------------------------------------------------------
-- Назначение: быстрый поиск клиента по фамилии или модели устройства.
SELECT 
    c.client_id,
    c.full_name,
    c.phone,
    d.device_id,
    d.brand,
    d.model
FROM sc.clients c
LEFT JOIN sc.devices d ON d.client_id = c.client_id
WHERE c.full_name ILIKE '%Иванов%'
   OR d.model ILIKE '%iPhone%'
   OR d.brand ILIKE '%Samsung%';


-- ------------------------------------------------------------
-- Q03: Вывести заказы с данными клиента, устройства и ответственного сотрудника.
-- JOIN не менее трёх таблиц.
-- ------------------------------------------------------------
-- Назначение: полная информация по заказам для отчёта приёмщика.
SELECT 
    o.order_id,
    o.received_date,
    o.status,
    c.full_name AS client,
    c.phone AS client_phone,
    d.brand || ' ' || d.model AS device,
    e.full_name AS employee
FROM sc.orders o
JOIN sc.devices d ON d.device_id = o.device_id
JOIN sc.clients c ON c.client_id = d.client_id
LEFT JOIN sc.employees e ON e.employee_id = o.employee_id
ORDER BY o.received_date DESC
LIMIT 20;


-- ------------------------------------------------------------
-- Q04: Вывести всех клиентов, включая тех, у кого нет заказов, с количеством заказов.
-- LEFT JOIN, COUNT, GROUP BY.
-- ------------------------------------------------------------
-- Назначение: анализ активности клиентов, выявление клиентов без заказов.
SELECT 
    c.client_id,
    c.full_name,
    c.phone,
    COUNT(o.order_id) AS orders_count
FROM sc.clients c
LEFT JOIN sc.devices d ON d.client_id = c.client_id
LEFT JOIN sc.orders o ON o.device_id = d.device_id
GROUP BY c.client_id, c.full_name, c.phone
ORDER BY orders_count DESC, c.full_name;


-- ------------------------------------------------------------
-- Q05: Рассчитать стоимость каждого заказа с учётом количества и цены позиций.
-- SUM, GROUP BY.
-- ------------------------------------------------------------
-- Назначение: итоговая сумма по каждому заказу.
SELECT 
    o.order_id,
    o.status,
    o.received_date,
    SUM(oi.quantity * oi.price_at_order) AS total_cost
FROM sc.orders o
JOIN sc.order_items oi ON oi.order_id = o.order_id
GROUP BY o.order_id, o.status, o.received_date
ORDER BY total_cost DESC;


-- ------------------------------------------------------------
-- Q06: Найти сотрудников, обработавших не менее заданного количества завершённых заказов.
-- GROUP BY, HAVING.
-- ------------------------------------------------------------
-- Назначение: оценка загрузки мастеров (не менее 3 завершённых заказов).
SELECT 
    e.employee_id,
    e.full_name,
    e.position,
    COUNT(o.order_id) AS completed_orders
FROM sc.employees e
JOIN sc.orders o ON o.employee_id = e.employee_id
WHERE o.status = 'завершён'
GROUP BY e.employee_id, e.full_name, e.position
HAVING COUNT(o.order_id) >= 3
ORDER BY completed_orders DESC;


-- ------------------------------------------------------------
-- Q07: Найти заказы, стоимость которых превышает среднюю стоимость заказов с позициями.
-- Подзапрос или CTE, агрегирование.
-- ------------------------------------------------------------
-- Назначение: выявление дорогих заказов относительно среднего.
WITH order_totals AS (
    SELECT 
        o.order_id,
        SUM(oi.quantity * oi.price_at_order) AS total_cost
    FROM sc.orders o
    JOIN sc.order_items oi ON oi.order_id = o.order_id
    GROUP BY o.order_id
)
SELECT 
    ot.order_id,
    ot.total_cost,
    ROUND((SELECT AVG(total_cost) FROM order_totals), 2) AS avg_cost
FROM order_totals ot
WHERE ot.total_cost > (SELECT AVG(total_cost) FROM order_totals)
ORDER BY ot.total_cost DESC;


-- ------------------------------------------------------------
-- Q08: Вывести просроченные незавершённые заказы.
-- Сравнение дат, фильтрация по статусу.
-- ------------------------------------------------------------
-- Назначение: контроль просрочек (плановая дата уже прошла, статус не «завершён» и не «отменён»).
SELECT 
    o.order_id,
    o.received_date,
    o.planned_end_date,
    o.status,
    CURRENT_DATE - o.planned_end_date AS days_overdue,
    d.brand || ' ' || d.model AS device,
    e.full_name AS employee
FROM sc.orders o
JOIN sc.devices d ON d.device_id = o.device_id
LEFT JOIN sc.employees e ON e.employee_id = o.employee_id
WHERE o.status IN ('принят', 'в_работе')
  AND o.planned_end_date < CURRENT_DATE
ORDER BY o.planned_end_date;


-- ------------------------------------------------------------
-- Q09: Сформировать список наиболее востребованных услуг с ограничением количества строк.
-- JOIN, GROUP BY, ORDER BY, LIMIT.
-- ------------------------------------------------------------
-- Назначение: топ-5 самых часто заказываемых услуг.
SELECT 
    s.service_id,
    s.service_name,
    s.price,
    COUNT(oi.item_id) AS times_ordered,
    SUM(oi.quantity) AS total_quantity
FROM sc.services s
JOIN sc.order_items oi ON oi.service_id = s.service_id
GROUP BY s.service_id, s.service_name, s.price
ORDER BY times_ordered DESC, total_quantity DESC
LIMIT 5;


-- ------------------------------------------------------------
-- Q10: Сформировать сводку по заказам за выбранный месяц: количество по статусам 
-- и стоимость завершённых заказов.
-- Агрегирование, CASE или FILTER.
-- ------------------------------------------------------------
-- Назначение: месячная сводка (пример — ноябрь 2025).
SELECT 
    COUNT(*) FILTER (WHERE status = 'принят') AS accepted_count,
    COUNT(*) FILTER (WHERE status = 'в_работе') AS in_progress_count,
    COUNT(*) FILTER (WHERE status = 'завершён') AS completed_count,
    COUNT(*) FILTER (WHERE status = 'отменён') AS cancelled_count,
    COALESCE(SUM(oi.quantity * oi.price_at_order) 
             FILTER (WHERE o.status = 'завершён'), 0) AS completed_revenue
FROM sc.orders o
LEFT JOIN sc.order_items oi ON oi.order_id = o.order_id
WHERE o.received_date >= '2025-11-01' 
  AND o.received_date < '2025-12-01';
