-- Fintech Payment & Webhook Incident Investigation Schema (PostgreSQL)

CREATE TABLE users (
    user_id VARCHAR(20) PRIMARY KEY,
    email VARCHAR(120) NOT NULL,
    country_code CHAR(2) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE orders (
    order_id VARCHAR(20) PRIMARY KEY,
    user_id VARCHAR(20) REFERENCES users(user_id),
    total_amount NUMERIC(10, 2) NOT NULL,
    currency CHAR(3) NOT NULL,
    status VARCHAR(20) NOT NULL, -- 'pending', 'paid', 'cancelled'
    created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE transactions (
    tx_id VARCHAR(20) PRIMARY KEY,
    order_id VARCHAR(20) REFERENCES orders(order_id),
    provider VARCHAR(30) NOT NULL, -- 'stripe', 'checkout', 'adyen'
    amount NUMERIC(10, 2) NOT NULL,
    currency CHAR(3) NOT NULL,
    status VARCHAR(20) NOT NULL, -- 'authorized', 'captured', 'failed'
    error_code VARCHAR(50),
    idempotency_key VARCHAR(64),
    created_at TIMESTAMPTZ NOT NULL
);

CREATE TABLE webhook_events (
    event_id VARCHAR(20) PRIMARY KEY,
    tx_id VARCHAR(20) REFERENCES transactions(tx_id),
    event_type VARCHAR(50) NOT NULL,
    http_status INT,
    retry_count INT DEFAULT 0,
    last_attempt_at TIMESTAMPTZ NOT NULL
);

-- Seed Data with Realistic Production Incident Scenarios
INSERT INTO users VALUES
('usr_101', 'amelia@merchant.eu', 'FR', '2026-09-10 08:15:00+00'),
('usr_102', 'karim@shop.tn', 'TN', '2026-10-02 14:30:00+00'),
('usr_103', 'lucas@store.de', 'DE', '2026-11-18 19:45:00+00');

INSERT INTO orders VALUES
('ord_5001', 'usr_101', 250.00, 'EUR', 'pending', '2026-12-15 23:50:00+00'), -- Stuck order despite captured tx
('ord_5002', 'usr_102', 120.00, 'USD', 'paid', '2026-12-16 01:10:00+00'),    -- Double-charged order
('ord_5003', 'usr_103', 89.90,  'EUR', 'pending', '2026-12-16 02:05:00+00'); -- Declined payment

INSERT INTO transactions VALUES
('tx_9001', 'ord_5001', 'checkout', 250.00, 'EUR', 'captured', NULL, 'idem_aaa111', '2026-12-15 23:50:05+00'),
('tx_9002', 'ord_5002', 'stripe',   120.00, 'USD', 'captured', NULL, 'idem_bbb222', '2026-12-16 01:10:03+00'),
('tx_9003', 'ord_5002', 'stripe',   120.00, 'USD', 'captured', NULL, NULL,          '2026-12-16 01:10:04+00'), -- Duplicate without idempotency key
('tx_9004', 'ord_5003', 'adyen',     89.90, 'EUR', 'failed',   'insufficient_funds', 'idem_ccc333', '2026-12-16 02:05:08+00');

INSERT INTO webhook_events VALUES
('evt_7001', 'tx_9001', 'payment.captured', 504, 5, '2026-12-16 00:15:00+00'), -- Merchant endpoint timed out (504)
('evt_7002', 'tx_9002', 'payment.captured', 200, 1, '2026-12-16 01:10:05+00'),
('evt_7003', 'tx_9003', 'payment.captured', 200, 1, '2026-12-16 01:10:06+00');
