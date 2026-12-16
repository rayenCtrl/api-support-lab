-- ============================================================================
-- QUERY 1: Stuck Orders (Payment Captured, Order Still Pending)
-- Symptom: Customer reports money was deducted, but order remains 'pending'.
-- Root Cause Check: Join orders, captured transactions, and failed webhooks.
-- ============================================================================
SELECT 
    o.order_id,
    u.email,
    o.status AS order_status,
    t.tx_id,
    t.status AS tx_status,
    w.event_id,
    w.http_status AS webhook_http_status,
    w.retry_count
FROM orders o
JOIN users u ON o.user_id = u.user_id
JOIN transactions t ON o.order_id = t.order_id
LEFT JOIN webhook_events w ON t.tx_id = w.tx_id
WHERE o.status = 'pending'
  AND t.status = 'captured';


-- ============================================================================
-- QUERY 2: Duplicate Charge Detection (Multiple Captured Tx per Order)
-- Symptom: Merchant or customer reports double billing on a single order.
-- ============================================================================
SELECT 
    order_id,
    provider,
    currency,
    COUNT(tx_id) AS captured_count,
    SUM(amount) AS total_charged,
    ARRAY_AGG(tx_id ORDER BY created_at) AS transaction_ids,
    ARRAY_AGG(COALESCE(idempotency_key, 'MISSING_KEY') ORDER BY created_at) AS idempotency_keys
FROM transactions
WHERE status = 'captured'
GROUP BY order_id, provider, currency
HAVING COUNT(tx_id) > 1;


-- ============================================================================
-- QUERY 3: Webhook Delivery Failure Audit (Non-2xx Responses)
-- Symptom: Downstream merchant system is out of sync with gateway state.
-- ============================================================================
SELECT 
    w.event_id,
    w.event_type,
    w.http_status,
    w.retry_count,
    w.last_attempt_at,
    t.order_id,
    t.provider
FROM webhook_events w
JOIN transactions t ON w.tx_id = t.tx_id
WHERE w.http_status IS NULL 
   OR w.http_status NOT BETWEEN 200 AND 299
ORDER BY w.last_attempt_at DESC;


-- ============================================================================
-- QUERY 4: Cross-Midnight UTC vs Local Timezone Reconciliation
-- Symptom: Merchant claims a transaction happened on Dec 16 (CET/UTC+1),
--          but it is missing from their Dec 16 UTC settlement export.
-- ============================================================================
SELECT 
    tx_id,
    order_id,
    amount,
    currency,
    created_at AS utc_timestamp,
    created_at AT TIME ZONE 'Europe/Paris' AS cet_local_timestamp
FROM transactions
WHERE (created_at AT TIME ZONE 'Europe/Paris')::date = DATE '2026-12-16'
  AND created_at::date <> DATE '2026-12-16';


-- ============================================================================
-- QUERY 5: Payment Provider Failure Breakdown
-- Symptom: Spike in checkout declines; isolating error codes by gateway.
-- ============================================================================
SELECT 
    provider,
    COALESCE(error_code, 'unknown_error') AS error_code,
    COUNT(*) AS failure_count
FROM transactions
WHERE status = 'failed'
GROUP BY provider, error_code
ORDER BY failure_count DESC;
