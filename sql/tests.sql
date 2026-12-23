-- =============================================================================
-- Auto Repair Shop Database System (PostgreSQL 15+)
-- Course Practical Project — Standalone Deliverable: sql/tests.sql
--
-- Description:
--   Self-contained verification script covering:
--     - Part A: Required analytical queries Q1-Q9 (with expected results)
--     - Part B: Q10 constraint & referential integrity tests (-- FAIL EXPECTED
--               wrapped in DO $$ blocks so ON_ERROR_STOP=1 succeeds cleanly,
--               plus ON DELETE CASCADE & multi-NULL email tests in ROLLBACK)
--     - Part C: All 5 bonus trigger test scenarios (PASS / FAIL EXPECTED)
--     - Part D: Bonus views & final seed-state integrity check
--
-- Prerequisite:
--   Run sql/project.sql first on the target database.
--
-- Usage:
--   psql -U postgres -d auto_repair_shop -v ON_ERROR_STOP=1 -f sql/tests.sql
-- =============================================================================

\echo '====================================================================='
\echo 'PART A: REQUIRED ANALYTICAL QUERIES (Q1 - Q9)'
\echo '====================================================================='

-- -----------------------------------------------------------------------------
-- Q1: Repair history for customer 'Ali Ahmadi'
-- Expected: 1 row -> Ali Ahmadi | IR 11A111 | 2024-01-01 00:00:00 | 50.00
-- -----------------------------------------------------------------------------
\echo '--- Q1: Repair history for Ali Ahmadi ---'
SELECT
    c.full_name  AS customer_name,
    v.plate_no,
    ro.opened_at,
    ro.labor_cost
FROM customer c
JOIN vehicle v       ON v.customer_id = c.customer_id
JOIN repair_order ro ON ro.vin = v.vin
WHERE c.full_name = 'Ali Ahmadi'
ORDER BY ro.opened_at ASC, ro.order_id ASC;

-- -----------------------------------------------------------------------------
-- Q2: Total confirmed revenue from PAID invoices
-- Expected: 281.00 (62 + 72 + 35 + 42 + 70)
-- -----------------------------------------------------------------------------
\echo '--- Q2: Total confirmed revenue from PAID invoices ---'
SELECT
    COALESCE(SUM(p.amount), 0)::NUMERIC(12, 2) AS total_paid_revenue
FROM payment p
JOIN invoice i ON i.invoice_id = p.invoice_id
WHERE i.status = 'PAID';

-- -----------------------------------------------------------------------------
-- Q3: Most consumed part (by SUM of part_qty across all repair orders)
-- Expected: Spark Plug | total_qty_used = 4 | order_count = 1
-- Note: By order frequency (COUNT(*)), Oil Filter appears most (3 orders, 3 units).
-- -----------------------------------------------------------------------------
\echo '--- Q3: Top consumed part by total part_qty ---'
SELECT
    p.part_id,
    p.name                  AS part_name,
    SUM(ro.part_qty)        AS total_qty_used,
    COUNT(ro.order_id)      AS order_count
FROM repair_order ro
JOIN part p ON p.part_id = ro.part_id
GROUP BY p.part_id, p.name
ORDER BY total_qty_used DESC, order_count DESC
FETCH FIRST 1 ROWS WITH TIES;

-- -----------------------------------------------------------------------------
-- Q4: Debtors (customers with UNPAID or PARTIAL invoices) & remaining balance
-- Expected:
--   Hassan Nouri  | 09124444444 | 150.00 (Invoice 3: UNPAID)
--   Reza Karimi   | 09123333333 |  40.00 (Invoice 2: PARTIAL, 100/140)
--   Soheil Rahimi | 09128888888 |  27.00 (Invoice 8: PARTIAL,  40/67)
-- -----------------------------------------------------------------------------
\echo '--- Q4: Debtors with remaining balance ---'
WITH invoice_payments AS (
    SELECT
        i.invoice_id,
        i.order_id,
        i.total_amount,
        COALESCE(SUM(p.amount), 0)::NUMERIC(12, 2) AS paid_amount,
        (i.total_amount - COALESCE(SUM(p.amount), 0))::NUMERIC(12, 2) AS remaining_amount
    FROM invoice i
    LEFT JOIN payment p ON p.invoice_id = i.invoice_id
    WHERE i.status IN ('UNPAID', 'PARTIAL')
    GROUP BY i.invoice_id, i.order_id, i.total_amount
)
SELECT
    c.full_name,
    c.phone,
    SUM(ip.remaining_amount)::NUMERIC(12, 2) AS total_remaining_balance
FROM invoice_payments ip
JOIN repair_order ro ON ro.order_id = ip.order_id
JOIN vehicle v       ON v.vin = ro.vin
JOIN customer c      ON c.customer_id = v.customer_id
GROUP BY c.customer_id, c.full_name, c.phone
ORDER BY total_remaining_balance DESC, c.full_name ASC;

-- -----------------------------------------------------------------------------
-- Q5: Vehicles with no repair orders
-- Expected: Honda Civic (VIN009), Benz C200 (VIN010)
-- -----------------------------------------------------------------------------
\echo '--- Q5: Vehicles without any repair orders ---'
SELECT
    v.vin,
    v.plate_no,
    v.brand,
    v.model,
    v.model_year
FROM vehicle v
WHERE NOT EXISTS (
    SELECT 1
    FROM repair_order ro
    WHERE ro.vin = v.vin
)
ORDER BY v.vin ASC;

-- -----------------------------------------------------------------------------
-- Q6: Total repair cost (parts + labor) for BMW 320i (VIN006)
-- Expected: 149.00 (Orders 6: 72 + 7: 35 + 8: 42)
-- -----------------------------------------------------------------------------
\echo '--- Q6: Total cost for BMW 320i (VIN006) ---'
SELECT
    v.vin,
    v.brand,
    v.model,
    v.plate_no,
    COALESCE(SUM(ro.labor_cost + (ro.part_qty * p.unit_price)), 0)::NUMERIC(12, 2) AS total_cost
FROM vehicle v
LEFT JOIN repair_order ro ON ro.vin = v.vin
LEFT JOIN part p          ON p.part_id = ro.part_id
WHERE v.brand = 'BMW' AND v.model = '320i'
GROUP BY v.vin, v.brand, v.model, v.plate_no;

-- -----------------------------------------------------------------------------
-- Q7: VIP customers (more than 2 repair orders)
-- Expected: Nima Ahmadi | 09126666666 | 3
-- -----------------------------------------------------------------------------
\echo '--- Q7: VIP customers (> 2 repair orders) ---'
SELECT
    c.full_name,
    c.phone,
    COUNT(ro.order_id) AS order_count
FROM customer c
JOIN vehicle v       ON v.customer_id = c.customer_id
JOIN repair_order ro ON ro.vin = v.vin
GROUP BY c.customer_id, c.full_name, c.phone
HAVING COUNT(ro.order_id) > 2
ORDER BY order_count DESC, c.full_name ASC;

-- -----------------------------------------------------------------------------
-- Q8: Average labor_cost for CLOSED repair orders
-- Expected: 44.38 rounded (exact: 355 / 8 = 44.375)
-- -----------------------------------------------------------------------------
\echo '--- Q8: Average labor_cost for CLOSED orders ---'
SELECT
    ROUND(AVG(labor_cost), 2) AS avg_labor_cost_rounded,
    AVG(labor_cost)           AS avg_labor_cost_exact
FROM repair_order
WHERE status = 'CLOSED';

-- -----------------------------------------------------------------------------
-- Q9: Unused parts (never used in any repair order)
-- Expected: Timing Belt, Fuel Pump
-- -----------------------------------------------------------------------------
\echo '--- Q9: Unused parts ---'
SELECT
    p.part_id,
    p.name       AS part_name,
    p.unit_price,
    p.stock_qty
FROM part p
WHERE NOT EXISTS (
    SELECT 1
    FROM repair_order ro
    WHERE ro.part_id = p.part_id
)
ORDER BY p.part_id ASC;

\echo ''
\echo '====================================================================='
\echo 'PART B: Q10 CONSTRAINT & REFERENTIAL INTEGRITY TESTS'
\echo '====================================================================='

-- Test 10.1: Invalid customer phone (does not start with '09') -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO customer (customer_id, full_name, phone, email)
    VALUES (991, 'Bad Phone User', '08121111111', 'badphone@example.com');

    RAISE EXCEPTION 'FAIL [10.1]: Expected check_violation for invalid phone, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [10.1 - FAIL EXPECTED]: Phone without 09 prefix rejected -> %', SQLERRM;
END;
$$;

-- Test 10.2: Negative payment amount -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO payment (invoice_id, paid_at, amount, method)
    VALUES (3, '2024-02-01', -50.00, 'CASH');

    RAISE EXCEPTION 'FAIL [10.2]: Expected check_violation for negative payment amount, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [10.2 - FAIL EXPECTED]: Negative payment rejected -> %', SQLERRM;
END;
$$;

-- Test 10.3: Invalid repair_order status code -- FAIL EXPECTED
DO $$
DECLARE
    v_constraint TEXT;
BEGIN
    UPDATE repair_order
       SET status = 'PENDING'
     WHERE order_id = 2;

    RAISE EXCEPTION 'FAIL [10.3]: Expected check_violation for invalid status PENDING, but UPDATE succeeded.';
EXCEPTION
    WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
        IF v_constraint <> 'chk_repair_order_status' THEN
            RAISE EXCEPTION 'FAIL [10.3]: Expected chk_repair_order_status, got %.', v_constraint;
        END IF;
        RAISE NOTICE 'PASS [10.3 - FAIL EXPECTED]: Invalid status PENDING rejected -> %', SQLERRM;
END;
$$;

-- Test 10.4: OPEN order with non-NULL closed_at -- FAIL EXPECTED
DO $$
BEGIN
    UPDATE repair_order
       SET closed_at = '2024-01-05'
     WHERE order_id = 2;

    RAISE EXCEPTION 'FAIL [10.4]: Expected check_violation for OPEN order with closed_at, but UPDATE succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [10.4 - FAIL EXPECTED]: OPEN order with closed_at rejected -> %', SQLERRM;
END;
$$;

-- Test 10.5: Invalid vehicle plate_no format -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO vehicle (vin, plate_no, brand, model, model_year, customer_id)
    VALUES ('VIN999', 'TEH-1234', 'Test', 'Model', 2022, 1);

    RAISE EXCEPTION 'FAIL [10.5]: Expected check_violation for invalid plate_no format, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [10.5 - FAIL EXPECTED]: Invalid plate_no rejected -> %', SQLERRM;
END;
$$;

-- Test 10.6: Case-insensitive duplicate customer email -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO customer (customer_id, full_name, phone, email)
    VALUES (992, 'Dup Email User', '09120000001', 'ALI@example.com');

    RAISE EXCEPTION 'FAIL [10.6]: Expected unique_violation for duplicate email, but INSERT succeeded.';
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'PASS [10.6 - FAIL EXPECTED]: Duplicate email rejected -> %', SQLERRM;
END;
$$;

-- Test 10.7: Duplicate invoice for same repair_order (1-to-1) -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO invoice (order_id, issued_at)
    VALUES (1, '2024-01-10');

    RAISE EXCEPTION 'FAIL [10.7]: Expected unique_violation for duplicate invoice.order_id, but INSERT succeeded.';
EXCEPTION
    WHEN unique_violation THEN
        RAISE NOTICE 'PASS [10.7 - FAIL EXPECTED]: Second invoice for order_id=1 rejected -> %', SQLERRM;
END;
$$;

-- Test 10.8: RESTRICT delete of referenced customer -- FAIL EXPECTED
DO $$
BEGIN
    DELETE FROM customer WHERE customer_id = 1;

    RAISE EXCEPTION 'FAIL [10.8]: Expected restrict_violation deleting referenced customer, but DELETE succeeded.';
EXCEPTION
    WHEN restrict_violation THEN
        RAISE NOTICE 'PASS [10.8 - FAIL EXPECTED]: Deleting customer with vehicle rejected -> %', SQLERRM;
END;
$$;

-- Test 10.9: RESTRICT delete of referenced part -- FAIL EXPECTED
DO $$
BEGIN
    DELETE FROM part WHERE part_id = 2;

    RAISE EXCEPTION 'FAIL [10.9]: Expected restrict_violation deleting referenced part, but DELETE succeeded.';
EXCEPTION
    WHEN restrict_violation THEN
        RAISE NOTICE 'PASS [10.9 - FAIL EXPECTED]: Deleting referenced part rejected -> %', SQLERRM;
END;
$$;

-- Test 10.10: ON DELETE CASCADE removes invoice's payments (rolled back) -- PASS
\echo '--- Test 10.10: ON DELETE CASCADE invoice -> payment (inside ROLLBACK) ---'
BEGIN;
DO $$
DECLARE
    v_before INTEGER;
    v_after  INTEGER;
BEGIN
    SELECT COUNT(*) INTO v_before FROM payment WHERE invoice_id = 1;
    IF v_before <> 1 THEN
        RAISE EXCEPTION 'FAIL [10.10]: Expected 1 payment for invoice 1 before delete, found %.', v_before;
    END IF;

    DELETE FROM invoice WHERE invoice_id = 1;

    SELECT COUNT(*) INTO v_after FROM payment WHERE invoice_id = 1;
    IF v_after <> 0 THEN
        RAISE EXCEPTION 'FAIL [10.10]: Expected 0 payments after invoice delete, found %.', v_after;
    END IF;

    RAISE NOTICE 'PASS [10.10]: Deleting invoice 1 cascaded deletion of its payment (% -> %).', v_before, v_after;
END;
$$;
ROLLBACK;

-- Test 10.11: Multiple NULL emails allowed (rolled back) -- PASS
\echo '--- Test 10.11: Multiple NULL customer emails allowed (inside ROLLBACK) ---'
BEGIN;
DO $$
BEGIN
    INSERT INTO customer (full_name, phone, email) VALUES ('No Email A', '09190000001', NULL);
    INSERT INTO customer (full_name, phone, email) VALUES ('No Email B', '09190000002', NULL);
    RAISE NOTICE 'PASS [10.11]: Multiple customers with NULL email inserted cleanly.';
END;
$$;
ROLLBACK;

-- Test 10.12: CLOSED order with NULL closed_at or closed_at < opened_at -- FAIL EXPECTED
DO $$
DECLARE
    v_constraint TEXT;
BEGIN
    INSERT INTO repair_order (opened_at, status, closed_at, labor_cost, part_id, part_qty, vin)
    VALUES ('2024-02-01', 'CLOSED', NULL, 50.00, 10, 1, 'VIN009');

    RAISE EXCEPTION 'FAIL [10.12a]: Expected check_violation for CLOSED order with NULL closed_at, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
        IF v_constraint <> 'chk_repair_order_closed_at' THEN
            RAISE EXCEPTION 'FAIL [10.12a]: Expected chk_repair_order_closed_at, got %.', v_constraint;
        END IF;
        RAISE NOTICE 'PASS [10.12a - FAIL EXPECTED]: CLOSED order with NULL closed_at rejected -> %', SQLERRM;
END;
$$;

DO $$
DECLARE
    v_constraint TEXT;
BEGIN
    INSERT INTO repair_order (opened_at, status, closed_at, labor_cost, part_id, part_qty, vin)
    VALUES ('2024-02-10', 'CLOSED', '2024-02-05', 50.00, 10, 1, 'VIN009');

    RAISE EXCEPTION 'FAIL [10.12b]: Expected check_violation for closed_at < opened_at, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        GET STACKED DIAGNOSTICS v_constraint = CONSTRAINT_NAME;
        IF v_constraint <> 'chk_repair_order_closed_at' THEN
            RAISE EXCEPTION 'FAIL [10.12b]: Expected chk_repair_order_closed_at, got %.', v_constraint;
        END IF;
        RAISE NOTICE 'PASS [10.12b - FAIL EXPECTED]: CLOSED order with closed_at < opened_at rejected -> %', SQLERRM;
END;
$$;

\echo ''
\echo '====================================================================='
\echo 'PART C: BONUS TRIGGER TEST SCENARIOS (1 - 5)'
\echo '====================================================================='

-- Bonus Test 1: Insert repair_order with part_qty > current stock -- FAIL EXPECTED
-- AC Gas Can (part_id = 3) has post-seed stock_qty = 2; requesting 5 must fail.
DO $$
BEGIN
    INSERT INTO repair_order (opened_at, status, closed_at, labor_cost, part_id, part_qty, vin)
    VALUES ('2024-02-01', 'OPEN', NULL, 50.00, 3, 5, 'VIN009');

    RAISE EXCEPTION 'FAIL [Bonus 1]: Expected insufficient-stock error, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [Bonus 1 - FAIL EXPECTED]: Over-stock repair_order rejected -> %', SQLERRM;
END;
$$;

-- Bonus Test 2: Insert valid repair_order, verify stock drop & restore on DELETE -- PASS
\echo '--- Bonus Test 2: Stock deduct on INSERT & restore on DELETE (inside ROLLBACK) ---'
BEGIN;
SELECT part_id, name, stock_qty AS stock_before_insert FROM part WHERE part_id = 10;

INSERT INTO repair_order (order_id, opened_at, status, closed_at, labor_cost, part_id, part_qty, vin)
VALUES (100, '2024-02-02', 'OPEN', NULL, 60.00, 10, 2, 'VIN009');

SELECT part_id, name, stock_qty AS stock_after_insert FROM part WHERE part_id = 10;

DO $$
DECLARE
    v_stock_after_ins INTEGER;
    v_stock_after_del INTEGER;
BEGIN
    SELECT stock_qty INTO v_stock_after_ins FROM part WHERE part_id = 10;
    IF v_stock_after_ins <> 3 THEN
        RAISE EXCEPTION 'FAIL [Bonus 2]: Expected Fuel Pump stock = 3 after INSERT, got %.', v_stock_after_ins;
    END IF;

    DELETE FROM repair_order WHERE order_id = 100;

    SELECT stock_qty INTO v_stock_after_del FROM part WHERE part_id = 10;
    IF v_stock_after_del <> 5 THEN
        RAISE EXCEPTION 'FAIL [Bonus 2]: Expected Fuel Pump stock = 5 after DELETE, got %.', v_stock_after_del;
    END IF;

    RAISE NOTICE 'PASS [Bonus 2]: Fuel Pump stock deducted 5 -> % on INSERT and restored -> % on DELETE.',
        v_stock_after_ins, v_stock_after_del;
END;
$$;
ROLLBACK;

-- Bonus Test 3: Manual UPDATE of invoice.total_amount -- FAIL EXPECTED
DO $$
BEGIN
    UPDATE invoice
       SET total_amount = 999.00
     WHERE invoice_id = 1;

    RAISE EXCEPTION 'FAIL [Bonus 3]: Expected manual total_amount UPDATE to fail, but it succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [Bonus 3 - FAIL EXPECTED]: Manual total_amount UPDATE blocked -> %', SQLERRM;
END;
$$;

-- Bonus Test 4: Partial payment transitions UNPAID -> PARTIAL (then PAID) -- PASS
\echo '--- Bonus Test 4: Payment auto-updates invoice status (inside ROLLBACK) ---'
BEGIN;
SELECT invoice_id, total_amount, status AS status_before FROM invoice WHERE invoice_id = 3;

INSERT INTO payment (invoice_id, paid_at, amount, method)
VALUES (3, '2024-02-05', 50.00, 'CARD');

SELECT invoice_id, total_amount, status AS status_after_partial FROM invoice WHERE invoice_id = 3;

DO $$
DECLARE
    v_status VARCHAR(10);
BEGIN
    SELECT status INTO v_status FROM invoice WHERE invoice_id = 3;
    IF v_status <> 'PARTIAL' THEN
        RAISE EXCEPTION 'FAIL [Bonus 4]: Expected status PARTIAL after 50/150 payment, got %.', v_status;
    END IF;

    -- Complete remaining balance to verify PARTIAL -> PAID transition as well.
    INSERT INTO payment (invoice_id, paid_at, amount, method)
    VALUES (3, '2024-02-06', 100.00, 'TRANSFER');

    SELECT status INTO v_status FROM invoice WHERE invoice_id = 3;
    IF v_status <> 'PAID' THEN
        RAISE EXCEPTION 'FAIL [Bonus 4]: Expected status PAID after 150/150 payment, got %.', v_status;
    END IF;

    RAISE NOTICE 'PASS [Bonus 4]: Invoice 3 transitioned UNPAID -> PARTIAL -> PAID automatically.';
END;
$$;
ROLLBACK;

-- Bonus Test 5: Payment exceeding remaining invoice balance -- FAIL EXPECTED
-- Invoice 2 total = 140.00, paid = 100.00, remaining = 40.00; attempting 50.00 must fail.
DO $$
BEGIN
    INSERT INTO payment (invoice_id, paid_at, amount, method)
    VALUES (2, '2024-02-10', 50.00, 'CASH');

    RAISE EXCEPTION 'FAIL [Bonus 5]: Expected overpayment rejection, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [Bonus 5 - FAIL EXPECTED]: Overpayment on invoice 2 rejected -> %', SQLERRM;
END;
$$;

-- Bonus Test 5b: Additional payment on an already PAID invoice -- FAIL EXPECTED
DO $$
BEGIN
    INSERT INTO payment (invoice_id, paid_at, amount, method)
    VALUES (1, '2024-02-10', 10.00, 'CARD');

    RAISE EXCEPTION 'FAIL [Bonus 5b]: Expected rejection for payment on PAID invoice, but INSERT succeeded.';
EXCEPTION
    WHEN check_violation THEN
        RAISE NOTICE 'PASS [Bonus 5b - FAIL EXPECTED]: Payment on already PAID invoice 1 rejected -> %', SQLERRM;
END;
$$;

\echo ''
\echo '====================================================================='
\echo 'PART D: BONUS VIEWS & SEED INTEGRITY CHECK'
\echo '====================================================================='

\echo '--- View: InvoiceSummary ---'
SELECT * FROM InvoiceSummary;

\echo '--- View: v_critical_parts (stock_qty < 3) ---'
SELECT * FROM v_critical_parts;

\echo '--- Final Row Counts (must match untouched seed: 10/10/10/10/8/7) ---'
SELECT table_name, row_count
FROM (
    SELECT 'customer'     AS table_name, COUNT(*) AS row_count FROM customer
    UNION ALL SELECT 'vehicle',      COUNT(*) FROM vehicle
    UNION ALL SELECT 'part',         COUNT(*) FROM part
    UNION ALL SELECT 'repair_order', COUNT(*) FROM repair_order
    UNION ALL SELECT 'invoice',      COUNT(*) FROM invoice
    UNION ALL SELECT 'payment',      COUNT(*) FROM payment
) t
ORDER BY table_name;

\echo '====================================================================='
\echo 'ALL TESTS COMPLETED SUCCESSFULLY.'
\echo '====================================================================='
