-- 1. Користувацька функція: рахує фінальну суму заявки зі знижкою 10% (від 3 послуг)
--    та коефіцієнтом терміновості (використовує цикл FOR, IF та CASE)
CREATE OR REPLACE FUNCTION calculate_order_total(p_order_id INT)
RETURNS NUMERIC(10, 2)
LANGUAGE plpgsql
AS $$
DECLARE
    v_priority INT;
    v_item RECORD;
    v_subtotal NUMERIC(12, 2) := 0;
    v_items_count INT := 0;
BEGIN
    SELECT priority INTO v_priority
    FROM repair_orders
    WHERE order_id = p_order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Заявку з id=% не знайдено', p_order_id;
    END IF;

    FOR v_item IN
        SELECT quantity, unit_price
        FROM order_items
        WHERE order_id = p_order_id
    LOOP
        v_subtotal := v_subtotal + (v_item.quantity * v_item.unit_price);
        v_items_count := v_items_count + 1;
    END LOOP;

    -- Комплексна знижка 10%, якщо в заявці 3 і більше різних послуг
    IF v_items_count >= 3 THEN
        v_subtotal := v_subtotal * 0.90;
    END IF;

    -- Коригування вартості за пріоритетом заявки
    v_subtotal := CASE v_priority
        WHEN 3 THEN v_subtotal * 1.20  -- термінова заявка (+20%)
        WHEN 1 THEN v_subtotal * 0.95  -- низький пріоритет (-5%)
        ELSE v_subtotal                -- стандартний пріоритет
    END;

    RETURN ROUND(v_subtotal, 2);
END;
$$;

-- Демонстрація функції (для заявок №1, №2, №4)
SELECT
    order_id,
    priority,
    calculate_order_total(order_id) AS final_total
FROM repair_orders
WHERE order_id IN (1, 2, 4)
ORDER BY order_id;

-- 2. Збережена процедура: перевіряє статус заявки та активність майстра
--    і переводить заявку у статус 'completed'
CREATE OR REPLACE PROCEDURE complete_repair_order(
    p_order_id INT,
    p_technician_id INT
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_status VARCHAR(20);
    v_is_active BOOLEAN;
BEGIN
    SELECT status INTO v_status
    FROM repair_orders
    WHERE order_id = p_order_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Заявку з id=% не знайдено', p_order_id;
    END IF;

    IF v_status IN ('completed', 'cancelled') THEN
        RAISE EXCEPTION 'Заявку #% не можна завершити зі статусу "%"', p_order_id, v_status;
    END IF;

    SELECT is_active INTO v_is_active
    FROM technicians
    WHERE technician_id = p_technician_id;

    IF NOT FOUND OR NOT v_is_active THEN
        RAISE EXCEPTION 'Майстра з id=% не знайдено або він неактивний', p_technician_id;
    END IF;

    UPDATE repair_orders
    SET technician_id = COALESCE(technician_id, p_technician_id),
        status = 'completed',
        completed_at = CURRENT_TIMESTAMP
    WHERE order_id = p_order_id;

    RAISE NOTICE 'Заявку #% успішно завершено.', p_order_id;
END;
$$;

-- Демонстрація процедури (завершує заявку №5)
CALL complete_repair_order(5, 3);
SELECT order_id, technician_id, status, completed_at
FROM repair_orders
WHERE order_id = 5;     