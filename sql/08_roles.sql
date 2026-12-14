-- 08_roles.sql
-- Настройка ролей: оператор и наблюдатель.
-- Имена ролей уникальные (с суффиксом), чтобы не конфликтовать на общем сервере.
-- Пароли задаются локально администратором, в скрипте не указываются.

SET search_path TO sc, public;

-- ------------------------------------------------------------
-- Создание ролей
-- ------------------------------------------------------------
-- Роль оператора (может читать всё, добавлять и изменять заказы и позиции)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gm_operator_is24') THEN
        CREATE ROLE gm_operator_is24 WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END
$$;

-- Роль наблюдателя (только чтение)
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'gm_viewer_is24') THEN
        CREATE ROLE gm_viewer_is24 WITH LOGIN NOSUPERUSER NOCREATEDB NOCREATEROLE;
    END IF;
END
$$;

-- ------------------------------------------------------------
-- Права на схему
-- ------------------------------------------------------------
GRANT USAGE ON SCHEMA sc TO gm_operator_is24;
GRANT USAGE ON SCHEMA sc TO gm_viewer_is24;

-- ------------------------------------------------------------
-- Права оператора
-- ------------------------------------------------------------
-- Чтение всех рабочих таблиц
GRANT SELECT ON ALL TABLES IN SCHEMA sc TO gm_operator_is24;

-- INSERT и UPDATE только на заказы и позиции
GRANT INSERT, UPDATE ON sc.orders TO gm_operator_is24;
GRANT INSERT, UPDATE ON sc.order_items TO gm_operator_is24;

-- Последовательности для вставки
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA sc TO gm_operator_is24;

-- Запрет DELETE и изменение справочников
REVOKE DELETE ON ALL TABLES IN SCHEMA sc FROM gm_operator_is24;
REVOKE INSERT, UPDATE, DELETE ON sc.clients FROM gm_operator_is24;
REVOKE INSERT, UPDATE, DELETE ON sc.devices FROM gm_operator_is24;
REVOKE INSERT, UPDATE, DELETE ON sc.employees FROM gm_operator_is24;
REVOKE INSERT, UPDATE, DELETE ON sc.services FROM gm_operator_is24;
REVOKE INSERT, UPDATE, DELETE ON sc.device_types FROM gm_operator_is24;

-- ------------------------------------------------------------
-- Права наблюдателя
-- ------------------------------------------------------------
GRANT SELECT ON ALL TABLES IN SCHEMA sc TO gm_viewer_is24;

-- Явный запрет изменений
REVOKE INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA sc FROM gm_viewer_is24;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA sc FROM gm_viewer_is24;

-- ------------------------------------------------------------
-- Снятие лишних прав у PUBLIC (в пределах схемы)
-- ------------------------------------------------------------
REVOKE ALL ON SCHEMA sc FROM PUBLIC;
REVOKE ALL ON ALL TABLES IN SCHEMA sc FROM PUBLIC;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA sc FROM PUBLIC;

-- ------------------------------------------------------------
-- Проверка прав (выполнять под суперпользователем)
-- ------------------------------------------------------------
-- SELECT grantee, table_name, privilege_type
-- FROM information_schema.role_table_grants
-- WHERE table_schema = 'sc'
--   AND grantee IN ('gm_operator_is24', 'gm_viewer_is24')
-- ORDER BY grantee, table_name, privilege_type;
