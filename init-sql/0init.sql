CREATE DATABASE lakehouse_catalog;

\connect source

CREATE TABLE client_accounts (
    account_id    INT PRIMARY KEY,
    holder_name   TEXT          NOT NULL,
    city          TEXT          NOT NULL,
    status        TEXT          NOT NULL DEFAULT 'active',
    balance       NUMERIC(12,2) NOT NULL DEFAULT 0.00,
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

CREATE TABLE payment_orders (
    order_id      INT PRIMARY KEY,
    account_id    INT           NOT NULL REFERENCES client_accounts(account_id),
    order_status  TEXT          NOT NULL,
    total_amount  NUMERIC(12,2) NOT NULL,
    currency      TEXT          NOT NULL DEFAULT 'RUB',
    created_at    TIMESTAMPTZ   NOT NULL DEFAULT now(),
    updated_at    TIMESTAMPTZ   NOT NULL DEFAULT now()
);

ALTER TABLE client_accounts REPLICA IDENTITY FULL;
ALTER TABLE payment_orders  REPLICA IDENTITY FULL;

INSERT INTO client_accounts (account_id, holder_name, city, status, balance) VALUES
    (10, 'Смирнов А.В.', 'Новосибирск', 'active',   25000.00),
    (20, 'Кузнецова М.И.', 'Екатеринбург', 'blocked', 0.00);

INSERT INTO payment_orders (order_id, account_id, order_status, total_amount, currency) VALUES
    (501, 10, 'pending',  3200.50, 'RUB'),
    (502, 20, 'canceled', 1200.00, 'RUB');