-- База даних: Сервісний центр ремонту техніки (PostgreSQL, 3NF)

CREATE TABLE clients (
    client_id SERIAL PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    email VARCHAR(120) UNIQUE,
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE technicians (
    technician_id SERIAL PRIMARY KEY,
    full_name VARCHAR(120) NOT NULL,
    specialization VARCHAR(80) NOT NULL,
    phone VARCHAR(20) NOT NULL UNIQUE,
    is_active BOOLEAN NOT NULL DEFAULT TRUE,
    hired_at DATE NOT NULL DEFAULT CURRENT_DATE
);

CREATE TABLE services (
    service_id SERIAL PRIMARY KEY,
    title VARCHAR(120) NOT NULL UNIQUE,
    category VARCHAR(60) NOT NULL,
    base_price NUMERIC(10, 2) NOT NULL CHECK (base_price > 0),
    estimated_hours NUMERIC(4, 1) NOT NULL CHECK (estimated_hours > 0)
);

CREATE TABLE devices (
    device_id SERIAL PRIMARY KEY,
    client_id INT NOT NULL REFERENCES clients(client_id) ON DELETE CASCADE,
    device_type VARCHAR(50) NOT NULL,
    brand VARCHAR(60) NOT NULL,
    model VARCHAR(100) NOT NULL,
    serial_number VARCHAR(100) UNIQUE,
    purchased_year INT CHECK (purchased_year BETWEEN 1990 AND 2026)
);

CREATE TABLE repair_orders (
    order_id SERIAL PRIMARY KEY,
    device_id INT NOT NULL REFERENCES devices(device_id) ON DELETE CASCADE,
    technician_id INT REFERENCES technicians(technician_id) ON DELETE SET NULL,
    problem_description TEXT NOT NULL,
    status VARCHAR(20) NOT NULL DEFAULT 'pending'
        CHECK (status IN ('pending', 'in_progress', 'waiting_parts', 'completed', 'cancelled')),
    priority INT NOT NULL DEFAULT 2 CHECK (priority BETWEEN 1 AND 3),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    completed_at TIMESTAMP
);

CREATE TABLE order_items (
    order_item_id SERIAL PRIMARY KEY,
    order_id INT NOT NULL REFERENCES repair_orders(order_id) ON DELETE CASCADE,
    service_id INT NOT NULL REFERENCES services(service_id) ON DELETE RESTRICT,
    quantity INT NOT NULL DEFAULT 1 CHECK (quantity > 0),
    unit_price NUMERIC(10, 2) NOT NULL CHECK (unit_price >= 0),
    CONSTRAINT uq_order_service UNIQUE (order_id, service_id)
);