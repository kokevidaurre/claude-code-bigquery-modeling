-- Exercise 3: Building Fact Tables
-- Goal: Design and load fact tables with proper grain and measures

-- =============================================================================
-- UNDERSTANDING FACT TABLE GRAIN
-- =============================================================================
-- The grain defines what ONE ROW in your fact table represents.
-- Getting the grain right is critical - it's the foundation of your model.
--
-- Examples of grain:
-- - One row per order line item (most detailed for orders)
-- - One row per order (aggregated, loses line-level detail)
-- - One row per day per product per store (daily snapshot)
-- - One row per customer per month (periodic snapshot)
--
-- Rule: Define grain FIRST, then identify dimensions and measures that fit.


-- =============================================================================
-- STEP 1: Define the Grain
-- =============================================================================
-- For e-commerce orders, we'll use: ONE ROW PER ORDER LINE ITEM
--
-- This grain allows us to:
-- ✓ Analyze individual product performance
-- ✓ Calculate basket metrics (items per order)
-- ✓ Track discounts at line level
-- ✓ Roll up to any higher level (order, day, customer)
--
-- Trade-offs:
-- - More rows than order-level grain
-- - Slightly more storage cost
-- - Worth it for analytical flexibility


-- =============================================================================
-- STEP 2: Create Staging Data
-- =============================================================================
-- Simulate source data (would normally come from OLTP system)

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_orders` AS
SELECT
  'ORD-001' AS order_id, 1 AS line_number, 'C001' AS customer_id, 'SKU001' AS product_sku,
  TIMESTAMP '2024-01-15 10:30:00' AS order_timestamp, 'ONLINE' AS channel_id,
  1 AS quantity, 1199.00 AS unit_price, 0.00 AS discount_amount, 1199.00 AS line_total, 95.92 AS tax_amount
UNION ALL SELECT 'ORD-001', 2, 'C001', 'SKU003', TIMESTAMP '2024-01-15 10:30:00', 'ONLINE', 1, 249.00, 0.00, 249.00, 19.92
UNION ALL SELECT 'ORD-002', 1, 'C002', 'SKU002', TIMESTAMP '2024-01-16 14:22:00', 'ONLINE', 1, 1299.00, 129.90, 1169.10, 93.53
UNION ALL SELECT 'ORD-003', 1, 'C003', 'SKU004', TIMESTAMP '2024-01-17 09:15:00', 'STORE', 3, 19.99, 0.00, 59.97, 4.80
UNION ALL SELECT 'ORD-003', 2, 'C003', 'SKU005', TIMESTAMP '2024-01-17 09:15:00', 'STORE', 1, 129.99, 13.00, 116.99, 9.36
UNION ALL SELECT 'ORD-004', 1, 'C001', 'SKU003', TIMESTAMP '2024-01-20 16:45:00', 'ONLINE', 2, 249.00, 24.90, 473.10, 37.85
UNION ALL SELECT 'ORD-005', 1, 'C004', 'SKU001', TIMESTAMP '2024-01-22 11:00:00', 'ONLINE', 1, 1199.00, 0.00, 1199.00, 95.92;


-- Create channel dimension if not exists
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_channel` AS
SELECT -1 AS channel_sk, 'UNKNOWN' AS channel_id, 'Unknown' AS channel_type, 'Unknown' AS platform, 'Unknown' AS sub_channel, TRUE AS is_active, CURRENT_TIMESTAMP() AS loaded_at
UNION ALL SELECT 1, 'ONLINE', 'Digital', 'Web', 'Direct', TRUE, CURRENT_TIMESTAMP()
UNION ALL SELECT 2, 'STORE', 'Physical', 'Retail', 'Store', TRUE, CURRENT_TIMESTAMP()
UNION ALL SELECT 3, 'MOBILE_APP', 'Digital', 'Mobile', 'App', TRUE, CURRENT_TIMESTAMP();


-- =============================================================================
-- STEP 3: Create the Fact Table Structure
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.fact_order_lines` (
  -- ===== Grain columns (uniquely identify each row) =====
  order_id STRING NOT NULL,
  line_number INT64 NOT NULL,

  -- ===== Foreign keys to dimensions =====
  customer_sk INT64 NOT NULL,        -- FK to dim_customer
  product_sk INT64 NOT NULL,         -- FK to dim_product
  order_date_sk INT64 NOT NULL,      -- FK to dim_date
  channel_sk INT64 NOT NULL,         -- FK to dim_channel

  -- ===== Denormalized date for partitioning =====
  order_date DATE NOT NULL,

  -- ===== Measures (facts) =====
  -- Additive: can sum across all dimensions
  quantity INT64,
  unit_price NUMERIC(10,2),
  discount_amount NUMERIC(10,2),
  line_total NUMERIC(10,2),
  tax_amount NUMERIC(10,2),
  shipping_cost NUMERIC(10,2),

  -- Derived measure
  gross_margin NUMERIC(10,2),

  -- ===== Metadata =====
  source_created_at TIMESTAMP,
  loaded_at TIMESTAMP
)
PARTITION BY DATE_TRUNC(order_date, MONTH)
CLUSTER BY customer_sk, product_sk;


-- =============================================================================
-- STEP 4: Load Fact Table with Dimension Lookups
-- =============================================================================

INSERT INTO `YOUR_PROJECT.YOUR_DATASET.fact_order_lines`
SELECT
  -- Grain columns
  o.order_id,
  o.line_number,

  -- Dimension lookups (use -1 for unknown)
  COALESCE(c.customer_sk, -1) AS customer_sk,
  COALESCE(p.product_sk, -1) AS product_sk,
  COALESCE(d.date_sk, -1) AS order_date_sk,
  COALESCE(ch.channel_sk, -1) AS channel_sk,

  -- Denormalized date
  DATE(o.order_timestamp) AS order_date,

  -- Measures
  o.quantity,
  o.unit_price,
  o.discount_amount,
  o.line_total,
  o.tax_amount,
  0.00 AS shipping_cost,  -- Would come from order header

  -- Derived: gross margin = line_total - (cost * quantity)
  o.line_total - (COALESCE(p.unit_cost, 0) * o.quantity) AS gross_margin,

  -- Metadata
  o.order_timestamp AS source_created_at,
  CURRENT_TIMESTAMP() AS loaded_at

FROM `YOUR_PROJECT.YOUR_DATASET.stg_orders` o

-- Dimension lookups
LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.dim_customer` c
  ON o.customer_id = c.customer_id AND c.is_current = TRUE

LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.dim_product` p
  ON o.product_sku = p.product_id AND p.is_current = TRUE

LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.dim_date` d
  ON DATE(o.order_timestamp) = d.full_date

LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.dim_channel` ch
  ON o.channel_id = ch.channel_id;


-- =============================================================================
-- STEP 5: Validate the Fact Table
-- =============================================================================

-- Check row count matches staging
SELECT 'staging' AS source, COUNT(*) AS rows FROM `YOUR_PROJECT.YOUR_DATASET.stg_orders`
UNION ALL
SELECT 'fact', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines`;


-- Check for orphan keys (-1 means dimension lookup failed)
SELECT
  COUNTIF(customer_sk = -1) AS orphan_customers,
  COUNTIF(product_sk = -1) AS orphan_products,
  COUNTIF(order_date_sk = -1) AS orphan_dates,
  COUNTIF(channel_sk = -1) AS orphan_channels
FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines`;


-- Verify measures are reasonable
SELECT
  COUNT(*) AS total_lines,
  SUM(quantity) AS total_units,
  SUM(line_total) AS total_revenue,
  AVG(line_total) AS avg_line_value,
  MIN(line_total) AS min_line_value,
  MAX(line_total) AS max_line_value
FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines`;


-- =============================================================================
-- STEP 6: Sample Analytical Queries
-- =============================================================================

-- Revenue by product category
SELECT
  p.category_l1,
  p.category_l2,
  SUM(f.line_total) AS revenue,
  SUM(f.quantity) AS units_sold,
  COUNT(DISTINCT f.order_id) AS orders
FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines` f
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_product` p ON f.product_sk = p.product_sk
GROUP BY p.category_l1, p.category_l2
ORDER BY revenue DESC;


-- Revenue by customer segment and month
SELECT
  c.customer_segment,
  d.year,
  d.month_name,
  SUM(f.line_total) AS revenue,
  COUNT(DISTINCT f.order_id) AS orders,
  COUNT(DISTINCT f.customer_sk) AS unique_customers
FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines` f
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_customer` c ON f.customer_sk = c.customer_sk
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_date` d ON f.order_date_sk = d.date_sk
GROUP BY c.customer_segment, d.year, d.month_name
ORDER BY d.year, d.month_name, revenue DESC;


-- Channel performance comparison
SELECT
  ch.channel_type,
  ch.platform,
  SUM(f.line_total) AS revenue,
  SUM(f.discount_amount) AS discounts_given,
  ROUND(100.0 * SUM(f.discount_amount) / NULLIF(SUM(f.line_total + f.discount_amount), 0), 2) AS discount_rate_pct
FROM `YOUR_PROJECT.YOUR_DATASET.fact_order_lines` f
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_channel` ch ON f.channel_sk = ch.channel_sk
GROUP BY ch.channel_type, ch.platform
ORDER BY revenue DESC;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Create an aggregate fact table that pre-computes daily revenue
--  by product and channel, to speed up common dashboard queries."
--
-- Claude will suggest:
-- - Aggregate fact table DDL
-- - ETL to populate from detail fact
-- - Trade-offs (storage vs query performance)
