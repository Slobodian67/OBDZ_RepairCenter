-- Таблиця аудиту змін статусів (без FK CASCADE, щоб історія зберігалась після видалень)
CREATE TABLE IF NOT EXISTS order_status_logs (
    log_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20) NOT NULL,
    message TEXT NOT NULL,
    changed_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

-- 1. Тригерна функція BEFORE UPDATE:
--    блокує перехід зі статусу 'cancelled' у 'completed' та автозаповнює completed_at
CREATE OR REPLACE FUNCTION guard_repair_order_update()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF OLD.status = 'cancelled' AND NEW.status = 'completed' THEN
        RAISE EXCEPTION 'Неможливо завершити скасовану заявку #%!', OLD.order_id;
    END IF;

    IF NEW.status = 'completed' AND NEW.completed_at IS NULL THEN
        NEW.completed_at := CURRENT_TIMESTAMP;
    END IF;

    RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_before_update_repair_order ON repair_orders;
CREATE TRIGGER trg_before_update_repair_order
BEFORE UPDATE ON repair_orders
FOR EACH ROW
EXECUTE FUNCTION guard_repair_order_update();

-- 2. Тригерна функція AFTER INSERT OR UPDATE:
--    автоматично пише запис у order_status_logs при створенні або зміні статусу заявки
CREATE OR REPLACE FUNCTION log_repair_order_status()
RETURNS TRIGGER
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'INSERT' THEN
        INSERT INTO order_status_logs (order_id, old_status, new_status, message)
        VALUES (
            NEW.order_id,
            NULL,
            NEW.status,
            'Створено нову заявку зі статусом "' || NEW.status || '"'
        );
    ELSIF TG_OP = 'UPDATE' AND OLD.status IS DISTINCT FROM NEW.status THEN
        INSERT INTO order_status_logs (order_id, old_status, new_status, message)
        VALUES (
            NEW.order_id,
            OLD.status,
            NEW.status,
            'Статус змінено: "' || OLD.status || '" -> "' || NEW.status || '"'
        );
    END IF;

    RETURN NULL;
END;
$$;

DROP TRIGGER IF EXISTS trg_after_change_repair_order ON repair_orders;
CREATE TRIGGER trg_after_change_repair_order
AFTER INSERT OR UPDATE ON repair_orders
FOR EACH ROW
EXECUTE FUNCTION log_repair_order_status();

-- 3. Демонстрація роботи тригерів:
--    UPDATE не вказує completed_at вручну — його заповнить BEFORE-тригер,
--    а AFTER-тригер одразу запише зміну статусу в order_status_logs
UPDATE repair_orders
SET status = 'completed'
WHERE order_id = 3;

SELECT order_id, status, completed_at
FROM repair_orders
WHERE order_id = 3;

-- 4. Транзакція A (успішна, COMMIT): атомарне створення заявки разом із двома послугами
BEGIN;

WITH new_order AS (
    INSERT INTO repair_orders (device_id, technician_id, problem_description, status, priority)
    VALUES (2, 2, 'Заміна термопасти та профілактика', 'pending', 2)
    RETURNING order_id
)
INSERT INTO order_items (order_id, service_id, quantity, unit_price)
SELECT new_order.order_id, s.service_id, 1, s.base_price
FROM new_order
CROSS JOIN services s
WHERE s.title IN ('Діагностика', 'Чистка системи охолодження');

COMMIT;

-- 5. Транзакція B (відкат, ROLLBACK): тимчасова зміна пріоритету та її скасування
BEGIN;
UPDATE repair_orders SET priority = 1 WHERE order_id = 1;
SELECT order_id, priority AS priority_inside_tx FROM repair_orders WHERE order_id = 1;
ROLLBACK;

SELECT order_id, priority AS priority_after_rollback FROM repair_orders WHERE order_id = 1;

-- Перевірка журналу логів (мають бути 2 записи: UPDATE заявки №3 та INSERT із транзакції A)
SELECT * FROM order_status_logs ORDER BY log_id;