-- [п. 4a] UPDATE одного запису: призначаємо майстра на заявку №6
UPDATE repair_orders
SET technician_id = 1,
    status = 'in_progress'
WHERE order_id = 6;

-- [п. 4b] Bulk UPDATE за умовою: піднімаємо базову ціну на +10% для категорії «Смартфони»
UPDATE services
SET base_price = ROUND(base_price * 1.10, 2)
WHERE category = 'Смартфони';

-- [п. 4c] UPDATE із підзапитом у WHERE: підвищуємо пріоритет активним «дорогим» заявкам
UPDATE repair_orders
SET priority = 3
WHERE status IN ('pending', 'in_progress', 'waiting_parts')
  AND order_id IN (
      SELECT order_id
      FROM order_items
      GROUP BY order_id
      HAVING SUM(quantity * unit_price) > (
          SELECT AVG(order_sum)
          FROM (
              SELECT SUM(quantity * unit_price) AS order_sum
              FROM order_items
              GROUP BY order_id
          ) sub
      )
  );

-- [п. 5a] DELETE одного запису: видаляємо тестову скасовану заявку №7
DELETE FROM repair_orders
WHERE order_id = 7;

-- [п. 5b] Bulk DELETE за критерієм: очищаємо старі записи в архіві (до 18 листопада 2026)
DELETE FROM completed_orders_archive
WHERE completed_at < '2026-11-18 00:00:00';

-- [п. 5c] DELETE з NOT EXISTS: прибираємо клієнтів без жодного пристрою (Софія Гончар)
DELETE FROM clients c
WHERE NOT EXISTS (
    SELECT 1
    FROM devices d
    WHERE d.client_id = c.client_id
);