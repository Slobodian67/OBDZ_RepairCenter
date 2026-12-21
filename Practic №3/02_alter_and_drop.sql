-- 1. Додавання нових атрибутів до наявних таблиць
ALTER TABLE devices
    ADD COLUMN shelf_number INT;

ALTER TABLE repair_orders
    ADD COLUMN warranty_days INT DEFAULT 30;

-- 2. Зміна типу даних числової колонки на текстову
ALTER TABLE devices
    ALTER COLUMN shelf_number TYPE VARCHAR(20)
    USING shelf_number::VARCHAR;

-- 3. Додавання нових обмежень цілісності (CHECK)
ALTER TABLE repair_orders
    ADD CONSTRAINT chk_warranty_days
    CHECK (warranty_days >= 0 AND warranty_days <= 365);

ALTER TABLE repair_orders
    ADD CONSTRAINT chk_completed_after_created
    CHECK (completed_at IS NULL OR completed_at >= created_at);

-- 4. Видалення колонки
ALTER TABLE devices
    DROP COLUMN shelf_number;

-- 5. Створення і видалення допоміжної таблиці (щоб не зламати основні 6 таблиць)
CREATE TABLE temp_device_accessories (
    accessory_id SERIAL PRIMARY KEY,
    device_id INT NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
    accessory_name VARCHAR(80) NOT NULL
);

DROP TABLE temp_device_accessories;

-- Приклад каскадного видалення основної таблиці (НЕ запускати перед ПР №4):
-- DROP TABLE IF EXISTS repair_orders CASCADE;