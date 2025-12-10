-- Generate Changes for SCD Testing
-- Run this AFTER generate_data.sql to simulate daily changes
--
-- This script creates:
-- - Customer attribute changes (segment, address)
-- - New customers
-- - Product price changes
-- - New products

-- =============================================================================
-- DAY 2: Simulate Changes
-- =============================================================================

-- Create a "day 2" staging table with changes
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_customers_day2` AS

-- Existing customers with NO changes (~80%)
SELECT * FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`
WHERE MOD(CAST(SUBSTR(customer_id, 6) AS INT64), 10) < 8

UNION ALL

-- Existing customers with SEGMENT changes (~10%)
-- Simulates upgrades/downgrades
SELECT
  customer_id,
  first_name,
  last_name,
  email,
  phone,
  address_line1,
  city,
  state,
  postal_code,
  country,
  CASE customer_segment
    WHEN 'Standard' THEN 'Premium'      -- Upgrade
    WHEN 'New' THEN 'Standard'          -- Graduated from new
    WHEN 'Inactive' THEN 'Standard'     -- Reactivated
    ELSE customer_segment
  END AS customer_segment,
  acquisition_channel,
  signup_date,
  CURRENT_TIMESTAMP() AS created_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`
WHERE MOD(CAST(SUBSTR(customer_id, 6) AS INT64), 10) = 8

UNION ALL

-- Existing customers with ADDRESS changes (~10%)
-- Simulates moves
SELECT
  customer_id,
  first_name,
  last_name,
  email,
  phone,
  CONCAT('NEW ', address_line1) AS address_line1,
  CASE city
    WHEN 'New York' THEN 'Los Angeles'
    WHEN 'Los Angeles' THEN 'Chicago'
    WHEN 'Chicago' THEN 'Houston'
    ELSE 'Seattle'
  END AS city,
  CASE city
    WHEN 'New York' THEN 'CA'
    WHEN 'Los Angeles' THEN 'IL'
    WHEN 'Chicago' THEN 'TX'
    ELSE 'WA'
  END AS state,
  postal_code,
  country,
  customer_segment,
  acquisition_channel,
  signup_date,
  CURRENT_TIMESTAMP() AS created_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`
WHERE MOD(CAST(SUBSTR(customer_id, 6) AS INT64), 10) = 9

UNION ALL

-- NEW customers (20 new)
SELECT
  CONCAT('CUST-', LPAD(CAST(1000 + num AS STRING), 6, '0')) AS customer_id,
  CASE MOD(num, 5)
    WHEN 0 THEN 'Alex'
    WHEN 1 THEN 'Jordan'
    WHEN 2 THEN 'Taylor'
    WHEN 3 THEN 'Morgan'
    ELSE 'Casey'
  END AS first_name,
  CASE MOD(num, 4)
    WHEN 0 THEN 'NewCustomer'
    WHEN 1 THEN 'Freshsign'
    WHEN 2 THEN 'JustJoined'
    ELSE 'Newcomer'
  END AS last_name,
  CONCAT('new.customer', num, '@email.com') AS email,
  CONCAT('555-99', LPAD(CAST(num AS STRING), 2, '0')) AS phone,
  CONCAT(CAST(num * 100 AS STRING), ' New Street') AS address_line1,
  'Miami' AS city,
  'FL' AS state,
  '33101' AS postal_code,
  'USA' AS country,
  'New' AS customer_segment,
  'Organic' AS acquisition_channel,
  CURRENT_DATE() AS signup_date,
  CURRENT_TIMESTAMP() AS created_at
FROM UNNEST(GENERATE_ARRAY(1, 20)) AS num;


-- =============================================================================
-- PRODUCT CHANGES
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_products_day2` AS

-- Existing products with NO price changes (~90%)
SELECT * FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`
WHERE MOD(CAST(SUBSTR(product_id, 5) AS INT64), 10) != 0

UNION ALL

-- Existing products with PRICE changes (~10%)
SELECT
  product_id,
  product_name,
  description,
  brand,
  category_l1,
  category_l2,
  category_l3,
  unit_cost,
  ROUND(standard_price * 1.05, 2) AS standard_price,  -- 5% price increase
  price_tier,
  is_active,
  CURRENT_TIMESTAMP() AS created_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`
WHERE MOD(CAST(SUBSTR(product_id, 5) AS INT64), 10) = 0

UNION ALL

-- NEW products (5 new)
SELECT
  CONCAT('SKU-', LPAD(CAST(100 + num AS STRING), 4, '0')) AS product_id,
  CASE num
    WHEN 1 THEN 'New Smart Watch'
    WHEN 2 THEN 'Wireless Charger'
    WHEN 3 THEN 'USB-C Hub'
    WHEN 4 THEN 'Laptop Stand'
    ELSE 'Desk Mat'
  END AS product_name,
  'New product description' AS description,
  'NewBrand' AS brand,
  'Electronics' AS category_l1,
  'Accessories' AS category_l2,
  'Accessories' AS category_l3,
  CASE num
    WHEN 1 THEN 149.00
    WHEN 2 THEN 25.00
    WHEN 3 THEN 45.00
    WHEN 4 THEN 55.00
    ELSE 35.00
  END AS unit_cost,
  CASE num
    WHEN 1 THEN 249.99
    WHEN 2 THEN 49.99
    WHEN 3 THEN 79.99
    WHEN 4 THEN 99.99
    ELSE 59.99
  END AS standard_price,
  'Mid-Range' AS price_tier,
  TRUE AS is_active,
  CURRENT_TIMESTAMP() AS created_at
FROM UNNEST(GENERATE_ARRAY(1, 5)) AS num;


-- =============================================================================
-- VERIFICATION
-- =============================================================================

-- Compare day 1 vs day 2
SELECT 'Customers Day 1' AS dataset, COUNT(*) AS rows FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers`
UNION ALL SELECT 'Customers Day 2', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers_day2`
UNION ALL SELECT 'Products Day 1', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_products`
UNION ALL SELECT 'Products Day 2', COUNT(*) FROM `YOUR_PROJECT.YOUR_DATASET.stg_products_day2`;


-- Identify changes
SELECT
  'Segment Changes' AS change_type,
  COUNT(*) AS count
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers` d1
JOIN `YOUR_PROJECT.YOUR_DATASET.stg_customers_day2` d2
  ON d1.customer_id = d2.customer_id
WHERE d1.customer_segment != d2.customer_segment

UNION ALL

SELECT
  'Address Changes',
  COUNT(*)
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers` d1
JOIN `YOUR_PROJECT.YOUR_DATASET.stg_customers_day2` d2
  ON d1.customer_id = d2.customer_id
WHERE d1.city != d2.city

UNION ALL

SELECT
  'New Customers',
  COUNT(*)
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers_day2` d2
LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.stg_customers` d1
  ON d1.customer_id = d2.customer_id
WHERE d1.customer_id IS NULL

UNION ALL

SELECT
  'Price Changes',
  COUNT(*)
FROM `YOUR_PROJECT.YOUR_DATASET.stg_products` d1
JOIN `YOUR_PROJECT.YOUR_DATASET.stg_products_day2` d2
  ON d1.product_id = d2.product_id
WHERE d1.standard_price != d2.standard_price

UNION ALL

SELECT
  'New Products',
  COUNT(*)
FROM `YOUR_PROJECT.YOUR_DATASET.stg_products_day2` d2
LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.stg_products` d1
  ON d1.product_id = d2.product_id
WHERE d1.product_id IS NULL;


-- =============================================================================
-- USAGE
-- =============================================================================
-- After running this script, you can practice SCD Type 2 patterns by:
--
-- 1. Loading dim_customer from stg_customers (initial load)
-- 2. Running the SCD Type 2 merge using stg_customers_day2
-- 3. Verifying history is tracked correctly
--
-- Ask Claude Code:
-- "Process stg_customers_day2 through the SCD Type 2 dimension.
--  Track segment and address changes, create new versions for changed records."
