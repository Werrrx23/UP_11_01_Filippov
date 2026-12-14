-- 01_create_database.sql
-- Создание отдельной базы данных для сервисного центра «ГаджетМастер».
-- Выполнять в подключении к служебной базе (postgres), вне транзакции.
-- Требуются права CREATEDB или роль с соответствующими полномочиями.

CREATE DATABASE gadgetmaster_db
    WITH 
    OWNER = current_user
    ENCODING = 'UTF8'
    LC_COLLATE = 'ru_RU.UTF-8'
    LC_CTYPE = 'ru_RU.UTF-8'
    TEMPLATE = template0;

-- После создания подключиться к gadgetmaster_db и выполнить 02_schema.sql
