-- 1. Звичайний INSERT (один запис)
INSERT INTO clients (full_name, phone, email)
VALUES ('Іван Коваленко', '+380501112233', 'ivan.k@example.com');

-- 2. Bulk INSERT (пакетне додавання) у довідникові таблиці
INSERT INTO clients (full_name, phone, email) VALUES
    ('Олена Ткач', '+380672223344', 'olena.t@example.com'),
    ('Максим Поліщук', '+380933334455', 'maksym.p@example.com'),
    ('Софія Гончар', '+380664445566', 'sofiia.h@example.com'),     -- без пристроїв (для DELETE з NOT EXISTS)
    ('Артем Лисенко', '+380995556677', 'artem.l@example.com'),
    ('Наталія Кравченко', '+380506667788', NULL);                  -- email необов'язковий

INSERT INTO technicians (full_name, specialization, phone, is_active, hired_at) VALUES
    ('Олександр Бондар', 'Смартфони', '+380631001001', TRUE, '2023-03-15'),
    ('Марія Савченко', 'Ноутбуки', '+380632002002', TRUE, '2022-09-01'),
    ('Віталій Романюк', 'Планшети та ПК', '+380633003003', TRUE, '2024-01-20'),
    ('Дмитро Мельник', 'Ігрові консолі', '+380634004004', TRUE, '2026-12-01'); -- без заявок (для LEFT/FULL JOIN)

INSERT INTO services (title, category, base_price, estimated_hours) VALUES
    ('Діагностика', 'Загальне', 350.00, 0.5),
    ('Заміна дисплея', 'Смартфони', 3200.00, 2.0),
    ('Заміна акумулятора', 'Смартфони', 1400.00, 1.0),
    ('Чистка системи охолодження', 'Ноутбуки', 950.00, 1.5),
    ('Ремонт материнської плати', 'Ноутбуки', 4500.00, 5.0),
    ('Встановлення ОС та драйверів', 'ПЗ', 700.00, 1.0),
    ('Відновлення даних з HDD', 'Носії', 2800.00, 4.0); -- послуга без жодного замовлення

INSERT INTO devices (client_id, device_type, brand, model, serial_number, purchased_year) VALUES
    (1, 'Смартфон', 'Apple', 'iPhone 13', 'SN-IPH13-001', 2022),
    (1, 'Ноутбук', 'Apple', 'MacBook Air M2', 'SN-MBA-002', 2023),
    (2, 'Ноутбук', 'Lenovo', 'ThinkPad T14', 'SN-LEN-003', 2021),
    (3, 'Смартфон', 'Samsung', 'Galaxy S23', 'SN-SAM-004', 2023),
    (5, 'Планшет', 'Xiaomi', 'Pad 6', 'SN-XIA-005', 2024),
    (6, 'Смартфон', 'Google', 'Pixel 8', 'SN-PIX-006', 2024);

INSERT INTO repair_orders (device_id, technician_id, problem_description, status, priority, created_at, completed_at) VALUES
    (1, 1, 'Тріснув екран після падіння', 'completed', 3, '2026-11-10 10:00:00', '2026-11-12 16:30:00'),
    (2, 2, 'Гріється під навантаженням, шумить кулер', 'completed', 2, '2026-11-15 11:20:00', '2026-11-16 15:00:00'),
    (3, 2, 'Не вмикається після пролиття кави', 'in_progress', 3, '2026-12-10 09:30:00', NULL),
    (4, 1, 'Швидко розряджається батарея', 'completed', 1, '2026-11-20 14:00:00', '2026-11-21 12:00:00'),
    (5, 3, 'Перевстановлення системи та діагностика', 'waiting_parts', 2, '2026-12-12 13:15:00', NULL),
    (6, NULL, 'Потрібна первинна діагностика', 'pending', 2, '2026-12-18 10:45:00', NULL), -- без майстра
    (1, 3, 'Тестова скасована заявка', 'cancelled', 1, '2026-12-01 08:00:00', NULL),      -- для DELETE
    (3, 2, 'Планова діагностика та чистка', 'completed', 1, '2026-12-02 10:00:00', '2026-12-02 18:00:00');

INSERT INTO order_items (order_id, service_id, quantity, unit_price) VALUES
    (1, 1, 1, 350.00),
    (1, 2, 1, 3200.00),
    (2, 1, 1, 350.00),
    (2, 4, 1, 950.00),
    (3, 1, 1, 350.00),
    (3, 5, 1, 4500.00),
    (4, 3, 1, 1400.00),
    (5, 1, 1, 350.00),
    (5, 6, 1, 700.00),
    (6, 1, 1, 350.00),
    (8, 4, 1, 950.00),
    (8, 6, 1, 700.00);

-- 3. INSERT ... SELECT (копіювання завершених заявок в архівну таблицю)
CREATE TABLE IF NOT EXISTS completed_orders_archive (
    archive_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL UNIQUE,
    device_id INT NOT NULL,
    technician_id INT,
    completed_at TIMESTAMP NOT NULL,
    archived_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

INSERT INTO completed_orders_archive (order_id, device_id, technician_id, completed_at)
SELECT order_id, device_id, technician_id, completed_at
FROM repair_orders
WHERE status = 'completed';

SELECT * FROM completed_orders_archive ORDER BY order_id;