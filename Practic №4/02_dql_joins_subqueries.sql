-- [п. 2] Клієнти, у яких середня вартість позиції вища за середню по базі, та загальна сума
SELECT
    c.client_id,
    c.full_name,
    ROUND(AVG(oi.quantity * oi.unit_price), 2) AS avg_item_cost,
    SUM(oi.quantity * oi.unit_price) AS total_spent
FROM clients c
JOIN devices d ON d.client_id = c.client_id
JOIN repair_orders ro ON ro.device_id = d.device_id
JOIN order_items oi ON oi.order_id = ro.order_id
GROUP BY c.client_id, c.full_name
HAVING AVG(oi.quantity * oi.unit_price) > (
    SELECT AVG(quantity * unit_price) FROM order_items
)
ORDER BY total_spent DESC;

-- [п. 6] INNER JOIN (4 таблиці) із сортуванням та LIMIT
SELECT
    ro.order_id,
    c.full_name AS client_name,
    d.brand || ' ' || d.model AS device,
    t.full_name AS technician_name,
    ro.status,
    ro.priority
FROM repair_orders ro
INNER JOIN devices d ON d.device_id = ro.device_id
INNER JOIN clients c ON c.client_id = d.client_id
INNER JOIN technicians t ON t.technician_id = ro.technician_id
ORDER BY ro.priority DESC, ro.created_at DESC
LIMIT 5;

-- [п. 7a] LEFT JOIN: усі майстри разом із їхніми заявками (включно з майстром без заявок)
SELECT
    t.full_name AS technician_name,
    t.specialization,
    ro.order_id,
    ro.status
FROM technicians t
LEFT JOIN repair_orders ro ON ro.technician_id = t.technician_id
ORDER BY t.technician_id, ro.order_id;

-- [п. 7b] Пошук без відповідників (LEFT JOIN ... IS NULL): послуги, які ще не замовляли
SELECT s.service_id, s.title, s.category, s.base_price
FROM services s
LEFT JOIN order_items oi ON oi.service_id = s.service_id
WHERE oi.order_item_id IS NULL;

-- Альтернатива через NOT EXISTS
SELECT s.service_id, s.title, s.category
FROM services s
WHERE NOT EXISTS (
    SELECT 1
    FROM order_items oi
    WHERE oi.service_id = s.service_id
);

-- [п. 8] RIGHT JOIN: усі заявки, включно з нерозподіленою заявкою без майстра
SELECT
    t.full_name AS technician_name,
    ro.order_id,
    ro.problem_description,
    ro.status
FROM technicians t
RIGHT JOIN repair_orders ro ON ro.technician_id = t.technician_id
ORDER BY ro.order_id;

-- Рівнозначна заміна RIGHT JOIN перестановкою таблиць у LEFT JOIN
SELECT
    t.full_name AS technician_name,
    ro.order_id,
    ro.problem_description,
    ro.status
FROM repair_orders ro
LEFT JOIN technicians t ON ro.technician_id = t.technician_id
ORDER BY ro.order_id;

-- [п. 9] FULL OUTER JOIN: оглядовий звіт (видно і майстра без заявок, і заявку без майстра)
SELECT
    t.full_name AS technician_name,
    ro.order_id,
    ro.status
FROM technicians t
FULL OUTER JOIN repair_orders ro ON ro.technician_id = t.technician_id
ORDER BY t.full_name NULLS LAST, ro.order_id;

-- [п. 10a] Скалярний підзапит: заявки з сумою вище середньої суми заявки
SELECT
    oi.order_id,
    SUM(oi.quantity * oi.unit_price) AS order_total
FROM order_items oi
GROUP BY oi.order_id
HAVING SUM(oi.quantity * oi.unit_price) > (
    SELECT AVG(order_sum)
    FROM (
        SELECT SUM(quantity * unit_price) AS order_sum
        FROM order_items
        GROUP BY order_id
    ) sub
)
ORDER BY order_total DESC;

-- [п. 10b] Підзапит із множиною результатів (IN): клієнти з терміновими заявками (priority = 3)
SELECT client_id, full_name, phone
FROM clients
WHERE client_id IN (
    SELECT d.client_id
    FROM devices d
    JOIN repair_orders ro ON ro.device_id = d.device_id
    WHERE ro.priority = 3
);

-- [п. 10c] Корельований підзапит (EXISTS): майстри з хоча б однією завершеною заявкою
SELECT t.technician_id, t.full_name, t.specialization
FROM technicians t
WHERE EXISTS (
    SELECT 1
    FROM repair_orders ro
    WHERE ro.technician_id = t.technician_id
      AND ro.status = 'completed'
);

-- [п. 11] Агрегування з GROUP BY та HAVING: категорії послуг із середньою ціною вище загальної середньої
SELECT
    s.category,
    COUNT(oi.order_item_id) AS items_count,
    ROUND(AVG(oi.unit_price), 2) AS avg_order_price,
    SUM(oi.quantity * oi.unit_price) AS category_revenue
FROM services s
JOIN order_items oi ON oi.service_id = s.service_id
GROUP BY s.category
HAVING AVG(oi.unit_price) > (SELECT AVG(unit_price) FROM order_items)
ORDER BY category_revenue DESC;