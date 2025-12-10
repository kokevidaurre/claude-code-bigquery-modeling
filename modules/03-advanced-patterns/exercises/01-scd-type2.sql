-- Exercise 1: Slowly Changing Dimension Type 2
-- Goal: Track full history of dimension changes

-- =============================================================================
-- UNDERSTANDING SCD TYPE 2
-- =============================================================================
-- SCD Type 2 creates a new row for every change, preserving full history.
--
-- Use cases:
-- - Audit requirements (who was the customer's segment when they ordered?)
-- - Historical analysis (revenue by customer segment at time of order)
-- - Compliance (GDPR, financial regulations requiring change tracking)
--
-- Key columns:
-- - effective_date: When this version became active
-- - expiration_date: When this version was replaced (9999-12-31 if current)
-- - is_current: Boolean flag for easy filtering


-- =============================================================================
-- STEP 1: Create the SCD Type 2 Table Structure
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2` (
  -- Surrogate key (unique per VERSION)
  customer_sk INT64 NOT NULL,

  -- Natural key (same across all versions of same customer)
  customer_id STRING NOT NULL,

  -- Tracked attributes (changes trigger new version)
  first_name STRING,
  last_name STRING,
  email STRING,
  customer_segment STRING,
  city STRING,
  state STRING,
  country STRING,

  -- Non-tracked attributes (changes overwrite, no new version)
  phone STRING,
  last_login_date DATE,

  -- SCD Type 2 metadata
  effective_date DATE NOT NULL,
  expiration_date DATE NOT NULL,
  is_current BOOL NOT NULL,

  -- Change tracking
  row_hash STRING,              -- Hash of tracked columns for change detection
  dml_type STRING,              -- 'INSERT', 'UPDATE'

  -- ETL metadata
  source_system STRING,
  created_at TIMESTAMP,
  updated_at TIMESTAMP
);


-- Insert unknown row
INSERT INTO `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
VALUES (
  -1, 'UNKNOWN', 'Unknown', 'Customer', NULL, 'Unknown', 'Unknown', 'Unknown', 'Unknown',
  NULL, NULL,
  DATE '1900-01-01', DATE '9999-12-31', TRUE,
  'UNKNOWN', 'SYSTEM', 'SYSTEM', CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP()
);


-- =============================================================================
-- STEP 2: Initial Load
-- =============================================================================

-- Staging table with current source data
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_customers_daily` AS
SELECT 'C001' AS customer_id, 'John' AS first_name, 'Doe' AS last_name, 'john.doe@email.com' AS email, 'Premium' AS segment, 'New York' AS city, 'NY' AS state, 'USA' AS country, '555-0101' AS phone
UNION ALL SELECT 'C002', 'Jane', 'Smith', 'jane.smith@email.com', 'Standard', 'Los Angeles', 'CA', 'USA', '555-0102'
UNION ALL SELECT 'C003', 'Bob', 'Johnson', 'bob.j@email.com', 'Premium', 'Chicago', 'IL', 'USA', '555-0103';


-- Initial load procedure
INSERT INTO `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
SELECT
  -- Generate surrogate key starting from max existing + 1
  ROW_NUMBER() OVER (ORDER BY customer_id) + COALESCE(
    (SELECT MAX(customer_sk) FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`), 0
  ) AS customer_sk,

  customer_id,
  first_name,
  last_name,
  email,
  segment AS customer_segment,
  city,
  state,
  country,
  phone,
  NULL AS last_login_date,

  CURRENT_DATE() AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,

  -- Hash of tracked columns for change detection
  TO_HEX(MD5(CONCAT(
    COALESCE(first_name, ''),
    COALESCE(last_name, ''),
    COALESCE(email, ''),
    COALESCE(segment, ''),
    COALESCE(city, ''),
    COALESCE(state, ''),
    COALESCE(country, '')
  ))) AS row_hash,

  'INSERT' AS dml_type,
  'SOURCE_A' AS source_system,
  CURRENT_TIMESTAMP() AS created_at,
  CURRENT_TIMESTAMP() AS updated_at

FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers_daily`;


-- =============================================================================
-- STEP 3: Process Changes (Daily ETL)
-- =============================================================================

-- Simulate a day with changes
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.stg_customers_daily` AS
-- C001: No change
SELECT 'C001' AS customer_id, 'John' AS first_name, 'Doe' AS last_name, 'john.doe@email.com' AS email, 'Premium' AS segment, 'New York' AS city, 'NY' AS state, 'USA' AS country, '555-0101' AS phone
-- C002: Segment changed from Standard to Premium (tracked change = new version)
UNION ALL SELECT 'C002', 'Jane', 'Smith', 'jane.smith@email.com', 'Premium', 'Los Angeles', 'CA', 'USA', '555-0102'
-- C003: Phone changed (non-tracked = overwrite only)
UNION ALL SELECT 'C003', 'Bob', 'Johnson', 'bob.j@email.com', 'Premium', 'Chicago', 'IL', 'USA', '555-9999'
-- C004: New customer
UNION ALL SELECT 'C004', 'Alice', 'Williams', 'alice.w@email.com', 'Standard', 'Houston', 'TX', 'USA', '555-0104';


-- The SCD Type 2 MERGE pattern
MERGE INTO `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2` AS target
USING (
  -- Compare staging with current dimension rows
  SELECT
    stg.*,
    dim.customer_sk AS existing_sk,
    dim.row_hash AS existing_hash,
    TO_HEX(MD5(CONCAT(
      COALESCE(stg.first_name, ''),
      COALESCE(stg.last_name, ''),
      COALESCE(stg.email, ''),
      COALESCE(stg.segment, ''),
      COALESCE(stg.city, ''),
      COALESCE(stg.state, ''),
      COALESCE(stg.country, '')
    ))) AS new_hash,
    CASE
      WHEN dim.customer_sk IS NULL THEN 'INSERT'
      WHEN dim.row_hash != TO_HEX(MD5(CONCAT(
        COALESCE(stg.first_name, ''),
        COALESCE(stg.last_name, ''),
        COALESCE(stg.email, ''),
        COALESCE(stg.segment, ''),
        COALESCE(stg.city, ''),
        COALESCE(stg.state, ''),
        COALESCE(stg.country, '')
      ))) THEN 'UPDATE'
      ELSE 'NO_CHANGE'
    END AS action
  FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers_daily` stg
  LEFT JOIN `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2` dim
    ON stg.customer_id = dim.customer_id
    AND dim.is_current = TRUE
) AS source

-- Match on natural key + current flag
ON target.customer_id = source.customer_id AND target.is_current = TRUE

-- When tracked attributes change, expire the current row
WHEN MATCHED AND source.action = 'UPDATE' THEN
  UPDATE SET
    expiration_date = DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY),
    is_current = FALSE,
    updated_at = CURRENT_TIMESTAMP()

-- When only non-tracked attributes change, just update them
WHEN MATCHED AND source.action = 'NO_CHANGE' THEN
  UPDATE SET
    phone = source.phone,
    updated_at = CURRENT_TIMESTAMP()

-- New customers are handled separately (INSERT)
WHEN NOT MATCHED BY TARGET THEN
  INSERT (customer_sk, customer_id, first_name, last_name, email, customer_segment,
          city, state, country, phone, last_login_date, effective_date, expiration_date,
          is_current, row_hash, dml_type, source_system, created_at, updated_at)
  VALUES (
    -- Would use a sequence in production; here we use a subquery pattern
    (SELECT COALESCE(MAX(customer_sk), 0) + 1 FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`),
    source.customer_id, source.first_name, source.last_name, source.email, source.segment,
    source.city, source.state, source.country, source.phone, NULL,
    CURRENT_DATE(), DATE '9999-12-31', TRUE,
    source.new_hash, 'INSERT', 'SOURCE_A', CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP()
  );


-- Insert new versions for updated customers (separate INSERT after MERGE)
INSERT INTO `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
SELECT
  (SELECT MAX(customer_sk) + ROW_NUMBER() OVER () FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`) AS customer_sk,
  stg.customer_id,
  stg.first_name,
  stg.last_name,
  stg.email,
  stg.segment AS customer_segment,
  stg.city,
  stg.state,
  stg.country,
  stg.phone,
  NULL AS last_login_date,
  CURRENT_DATE() AS effective_date,
  DATE '9999-12-31' AS expiration_date,
  TRUE AS is_current,
  TO_HEX(MD5(CONCAT(
    COALESCE(stg.first_name, ''),
    COALESCE(stg.last_name, ''),
    COALESCE(stg.email, ''),
    COALESCE(stg.segment, ''),
    COALESCE(stg.city, ''),
    COALESCE(stg.state, ''),
    COALESCE(stg.country, '')
  ))) AS row_hash,
  'UPDATE' AS dml_type,
  'SOURCE_A' AS source_system,
  CURRENT_TIMESTAMP() AS created_at,
  CURRENT_TIMESTAMP() AS updated_at
FROM `YOUR_PROJECT.YOUR_DATASET.stg_customers_daily` stg
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2` dim
  ON stg.customer_id = dim.customer_id
WHERE dim.expiration_date = DATE_SUB(CURRENT_DATE(), INTERVAL 1 DAY)  -- Just expired
  AND dim.is_current = FALSE;


-- =============================================================================
-- STEP 4: Query the SCD Type 2 Dimension
-- =============================================================================

-- Get current customer view (most common query)
SELECT *
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
WHERE is_current = TRUE;


-- Get full history for a customer
SELECT *
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
WHERE customer_id = 'C002'
ORDER BY effective_date;


-- Point-in-time lookup: What was C002's segment on Jan 15?
SELECT customer_segment
FROM `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2`
WHERE customer_id = 'C002'
  AND DATE '2024-01-15' BETWEEN effective_date AND expiration_date;


-- Join fact to dimension "as of" order date
SELECT
  f.order_id,
  f.order_date,
  c.customer_segment AS segment_at_order_time,
  f.line_total
FROM fact_order_lines f
JOIN `YOUR_PROJECT.YOUR_DATASET.dim_customer_scd2` c
  ON f.customer_sk = c.customer_sk
  AND f.order_date BETWEEN c.effective_date AND c.expiration_date;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Implement soft deletes in this SCD Type 2 table.
--  When a customer is deleted from source, don't remove them,
--  but mark them as deleted while preserving history."
