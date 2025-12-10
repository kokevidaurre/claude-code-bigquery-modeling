-- Exercise 2: Building Dimension Tables
-- Goal: Create and populate dimension tables with surrogate keys

-- =============================================================================
-- UNDERSTANDING SURROGATE KEYS
-- =============================================================================
-- Surrogate keys are synthetic integers (1, 2, 3...) assigned by the warehouse.
-- They're better than natural keys (email, SKU) because:
--
-- 1. Consistent size: INT64 is always 8 bytes, strings vary
-- 2. Never change: Emails change, SKUs get reused
-- 3. Handle unknowns: -1 can mean "unknown customer"
-- 4. Support SCD: Multiple versions of same customer can exist
-- 5. Join performance: Integer comparisons are faster


-- =============================================================================
-- STEP 1: Generate the Date Dimension
-- =============================================================================
-- Date dimension is special - generate it once for many years

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_date` AS
WITH date_spine AS (
  -- Generate dates from 2020 to 2030
  SELECT date
  FROM UNNEST(GENERATE_DATE_ARRAY('2020-01-01', '2030-12-31')) AS date
)
SELECT
  -- Surrogate key as YYYYMMDD integer
  CAST(FORMAT_DATE('%Y%m%d', date) AS INT64) AS date_sk,
  date AS full_date,

  -- Standard calendar
  EXTRACT(YEAR FROM date) AS year,
  EXTRACT(QUARTER FROM date) AS quarter,
  EXTRACT(MONTH FROM date) AS month,
  FORMAT_DATE('%B', date) AS month_name,
  EXTRACT(WEEK FROM date) AS week_of_year,
  EXTRACT(DAY FROM date) AS day_of_month,
  EXTRACT(DAYOFWEEK FROM date) AS day_of_week,
  FORMAT_DATE('%A', date) AS day_name,

  -- Useful flags
  EXTRACT(DAYOFWEEK FROM date) IN (1, 7) AS is_weekend,
  FALSE AS is_holiday,  -- Populate with actual holidays
  NULL AS holiday_name,

  -- Relative dates (useful for "last 30 days" type queries)
  DATE_DIFF(CURRENT_DATE(), date, DAY) AS days_ago,
  DATE_DIFF(CURRENT_DATE(), date, WEEK) AS weeks_ago,
  DATE_DIFF(CURRENT_DATE(), date, MONTH) AS months_ago

FROM date_spine;

-- Add special rows for unknown/not applicable dates
INSERT INTO `YOUR_PROJECT.YOUR_DATASET.dim_date`
(date_sk, full_date, year, quarter, month, month_name, week_of_year,
 day_of_month, day_of_week, day_name, is_weekend, is_holiday, holiday_name,
 days_ago, weeks_ago, months_ago)
VALUES
  (-1, '1900-01-01', 1900, 1, 1, 'Unknown', 1, 1, 1, 'Unknown', FALSE, FALSE, NULL, NULL, NULL, NULL),
  (-2, '1900-01-02', 1900, 1, 1, 'Not Applicable', 1, 2, 2, 'Not Applicable', FALSE, FALSE, NULL, NULL, NULL, NULL);


-- =============================================================================
-- STEP 2: Create Customer Dimension with Surrogate Keys
-- =============================================================================
-- Assume we have a staging table with raw customer data

-- First, create staging table (simulating source data)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_customers` AS
SELECT
  'C001' AS customer_id, 'John' AS first_name, 'Doe' AS last_name,
  'john.doe@email.com' AS email, 'New York' AS city, 'NY' AS state, 'USA' AS country,
  'Premium' AS segment, 'Organic' AS acquisition_channel
UNION ALL SELECT 'C002', 'Jane', 'Smith', 'jane.smith@email.com', 'Los Angeles', 'CA', 'USA', 'Standard', 'Paid'
UNION ALL SELECT 'C003', 'Bob', 'Johnson', 'bob.j@email.com', 'Chicago', 'IL', 'USA', 'Premium', 'Referral'
UNION ALL SELECT 'C004', 'Alice', 'Williams', 'alice.w@email.com', 'Houston', 'TX', 'USA', 'New', 'Organic';


-- Now load into dimension with surrogate keys
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_customer` AS

-- First, insert the unknown customer row
SELECT
  -1 AS customer_sk,
  'UNKNOWN' AS customer_id,
  'Unknown' AS first_name,
  'Customer' AS last_name,
  NULL AS email,
  NULL AS phone,
  NULL AS address_line1,
  'Unknown' AS city,
  'Unknown' AS state,
  NULL AS postal_code,
  'Unknown' AS country,
  'Unknown' AS customer_segment,
  'Unknown' AS acquisition_channel,
  NULL AS first_order_date,
  0 AS lifetime_order_count,
  0.0 AS lifetime_revenue,
  DATE '1900-01-01' AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,
  'SYSTEM' AS source_system,
  CURRENT_TIMESTAMP() AS loaded_at

UNION ALL

-- Then load actual customers with generated surrogate keys
SELECT
  ROW_NUMBER() OVER (ORDER BY customer_id) AS customer_sk,
  customer_id,
  first_name,
  last_name,
  email,
  NULL AS phone,
  NULL AS address_line1,
  city,
  state,
  NULL AS postal_code,
  country,
  segment AS customer_segment,
  acquisition_channel,
  NULL AS first_order_date,
  0 AS lifetime_order_count,
  0.0 AS lifetime_revenue,
  CURRENT_DATE() AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,
  'SOURCE_A' AS source_system,
  CURRENT_TIMESTAMP() AS loaded_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`;


-- =============================================================================
-- STEP 3: Create Product Dimension
-- =============================================================================

-- Staging data
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_products` AS
SELECT
  'SKU001' AS product_id, 'iPhone 15 Pro' AS product_name, 'Apple' AS brand,
  'Electronics' AS cat_l1, 'Phones' AS cat_l2, 'Smartphones' AS cat_l3,
  899.00 AS cost, 1199.00 AS price
UNION ALL SELECT 'SKU002', 'MacBook Air M3', 'Apple', 'Electronics', 'Computers', 'Laptops', 999.00, 1299.00
UNION ALL SELECT 'SKU003', 'AirPods Pro', 'Apple', 'Electronics', 'Audio', 'Earbuds', 179.00, 249.00
UNION ALL SELECT 'SKU004', 'Basic T-Shirt', 'Generic', 'Apparel', 'Tops', 'T-Shirts', 8.00, 19.99
UNION ALL SELECT 'SKU005', 'Running Shoes', 'Nike', 'Apparel', 'Footwear', 'Athletic', 65.00, 129.99;


-- Load product dimension
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_product` AS

SELECT
  -1 AS product_sk,
  'UNKNOWN' AS product_id,
  'Unknown Product' AS product_name,
  NULL AS description,
  'Unknown' AS brand,
  'Unknown' AS category_l1,
  'Unknown' AS category_l2,
  'Unknown' AS category_l3,
  0.0 AS unit_cost,
  0.0 AS standard_price,
  'Unknown' AS price_tier,
  NULL AS weight_kg,
  FALSE AS is_active,
  DATE '1900-01-01' AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,
  'SYSTEM' AS source_system,
  CURRENT_TIMESTAMP() AS loaded_at

UNION ALL

SELECT
  ROW_NUMBER() OVER (ORDER BY product_id) AS product_sk,
  product_id,
  product_name,
  NULL AS description,
  brand,
  cat_l1 AS category_l1,
  cat_l2 AS category_l2,
  cat_l3 AS category_l3,
  cost AS unit_cost,
  price AS standard_price,
  CASE
    WHEN price < 50 THEN 'Budget'
    WHEN price < 200 THEN 'Mid-Range'
    WHEN price < 1000 THEN 'Premium'
    ELSE 'Luxury'
  END AS price_tier,
  NULL AS weight_kg,
  TRUE AS is_active,
  CURRENT_DATE() AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,
  'SOURCE_A' AS source_system,
  CURRENT_TIMESTAMP() AS loaded_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`;


-- =============================================================================
-- STEP 4: Lookup Functions for ETL
-- =============================================================================
-- When loading fact tables, you need to look up surrogate keys

-- Pattern: Use LEFT JOIN with COALESCE to handle missing values
SELECT
  o.order_id,
  o.line_number,
  COALESCE(c.customer_sk, -1) AS customer_sk,  -- Use -1 if customer not found
  COALESCE(p.product_sk, -1) AS product_sk,
  COALESCE(d.date_sk, -1) AS order_date_sk,
  o.quantity,
  o.unit_price,
  o.line_total
FROM staging_orders o
LEFT JOIN dim_customer c
  ON o.customer_id = c.customer_id AND c.is_current = TRUE
LEFT JOIN dim_product p
  ON o.product_sku = p.product_id AND p.is_current = TRUE
LEFT JOIN dim_date d
  ON DATE(o.order_timestamp) = d.full_date;


-- =============================================================================
-- STEP 5: Verify Dimension Quality
-- =============================================================================

-- Check for duplicate surrogate keys (should be 0)
SELECT customer_sk, COUNT(*) AS cnt
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer`
GROUP BY customer_sk
HAVING COUNT(*) > 1;

-- Check for missing unknown row
SELECT *
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer`
WHERE customer_sk = -1;

-- Check cardinality
SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT customer_sk) AS unique_sks,
  COUNT(DISTINCT customer_id) AS unique_natural_keys,
  COUNTIF(customer_sk = -1) AS unknown_rows
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer`;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Create a channel dimension with hierarchical attributes
--  (type -> platform -> sub_channel) and appropriate surrogate keys."
--
-- Claude will create:
-- - Channel dimension DDL
-- - Unknown row handling
-- - Sample data inserts
