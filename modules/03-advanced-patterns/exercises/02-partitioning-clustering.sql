-- Exercise 2: Partitioning and Clustering
-- Goal: Optimize large tables for query performance and cost

-- =============================================================================
-- UNDERSTANDING PARTITIONING
-- =============================================================================
-- Partitioning divides a table into segments based on a column value.
-- Benefits:
-- - Query only scans relevant partitions (cost savings!)
-- - Better performance for filtered queries
-- - Easier data lifecycle management (drop old partitions)
--
-- BigQuery partition types:
-- 1. Time-based: DATE, TIMESTAMP, or DATETIME column
-- 2. Integer range: Partition by numeric ranges
-- 3. Ingestion time: Based on when data was loaded (_PARTITIONTIME)


-- =============================================================================
-- UNDERSTANDING CLUSTERING
-- =============================================================================
-- Clustering sorts data WITHIN partitions based on column values.
-- Benefits:
-- - Faster queries when filtering/grouping on clustered columns
-- - Better compression (similar values stored together)
-- - No additional cost (automatic re-clustering)
--
-- Rules:
-- - Up to 4 clustering columns
-- - Order matters (first column is most important)
-- - Works best with medium cardinality columns
-- - Re-clustering happens automatically in the background


-- =============================================================================
-- STEP 1: Design Partitioning Strategy
-- =============================================================================
-- Consider your query patterns:
--
-- If queries typically filter by date range → Partition by date
-- If queries scan full history → Partitioning may not help much
-- If data has natural numeric groupings → Consider integer range
--
-- Example scenario:
-- fact_order_lines: 500M rows, 10M new rows/month
-- Common queries: Last 30 days, last quarter, specific months
-- → Partition by MONTH (order_date)

-- Monthly partitions (recommended for most fact tables)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.fact_orders_partitioned` (
  order_id STRING,
  order_date DATE,
  customer_sk INT64,
  product_sk INT64,
  channel_sk INT64,
  quantity INT64,
  line_total NUMERIC
)
PARTITION BY DATE_TRUNC(order_date, MONTH);


-- Daily partitions (for very high-volume tables with daily queries)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.fact_events_daily` (
  event_id STRING,
  event_timestamp TIMESTAMP,
  user_id STRING,
  event_type STRING,
  properties STRING
)
PARTITION BY DATE(event_timestamp);


-- Integer range partitions (for non-time-based scenarios)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_customer_by_id` (
  customer_sk INT64,
  customer_id STRING,
  customer_name STRING
)
PARTITION BY RANGE_BUCKET(customer_sk, GENERATE_ARRAY(0, 10000000, 100000));


-- Ingestion-time partitions (when source has no reliable timestamp)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.raw_events` (
  event_data STRING
)
PARTITION BY _PARTITIONDATE;


-- =============================================================================
-- STEP 2: Design Clustering Strategy
-- =============================================================================
-- Consider your filter and group-by patterns:
--
-- Common query: WHERE customer_sk = X → Cluster by customer_sk
-- Common query: WHERE category = X AND brand = Y → Cluster by category, brand
-- Common aggregation: GROUP BY region → Cluster by region

-- Clustered fact table
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized` (
  order_id STRING,
  order_date DATE,
  customer_sk INT64,
  product_sk INT64,
  category STRING,
  region STRING,
  quantity INT64,
  line_total NUMERIC
)
PARTITION BY DATE_TRUNC(order_date, MONTH)
CLUSTER BY customer_sk, category, region;
-- Clustering order: customer_sk first because point-lookups are common,
-- then category and region for aggregation queries


-- =============================================================================
-- STEP 3: Load Sample Data
-- =============================================================================

-- Generate sample data (would be much larger in production)
INSERT INTO `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
SELECT
  CONCAT('ORD-', CAST(num AS STRING)) AS order_id,
  DATE_ADD('2023-01-01', INTERVAL MOD(num, 365) DAY) AS order_date,
  MOD(num, 10000) AS customer_sk,
  MOD(num, 500) AS product_sk,
  CASE MOD(num, 5)
    WHEN 0 THEN 'Electronics'
    WHEN 1 THEN 'Apparel'
    WHEN 2 THEN 'Home'
    WHEN 3 THEN 'Sports'
    ELSE 'Other'
  END AS category,
  CASE MOD(num, 4)
    WHEN 0 THEN 'North'
    WHEN 1 THEN 'South'
    WHEN 2 THEN 'East'
    ELSE 'West'
  END AS region,
  MOD(num, 10) + 1 AS quantity,
  ROUND((MOD(num, 1000) + 1) * 1.5, 2) AS line_total
FROM UNNEST(GENERATE_ARRAY(1, 100000)) AS num;


-- =============================================================================
-- STEP 4: Query Comparison
-- =============================================================================

-- Query 1: Date range filter (benefits from partitioning)
-- Without partitioning: Scans all data
-- With partitioning: Only scans Q1 2023 partitions

SELECT
  SUM(line_total) AS total_revenue,
  COUNT(*) AS order_count
FROM `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
WHERE order_date BETWEEN '2023-01-01' AND '2023-03-31';


-- Query 2: Customer lookup (benefits from clustering)
-- Clustering allows BigQuery to skip blocks without that customer

SELECT
  order_date,
  SUM(line_total) AS customer_revenue
FROM `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
WHERE customer_sk = 1234
GROUP BY order_date
ORDER BY order_date;


-- Query 3: Category aggregation (benefits from clustering)
SELECT
  category,
  region,
  SUM(line_total) AS revenue,
  COUNT(*) AS orders
FROM `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
WHERE order_date >= '2023-06-01'
  AND category = 'Electronics'
GROUP BY category, region;


-- =============================================================================
-- STEP 5: Check Partition and Cluster Usage
-- =============================================================================

-- View partition information
SELECT
  table_name,
  partition_id,
  total_rows,
  total_logical_bytes / 1024 / 1024 AS size_mb
FROM `YOUR_PROJECT.YOUR_DATASET.INFORMATION_SCHEMA.PARTITIONS`
WHERE table_name = 'fact_orders_optimized'
ORDER BY partition_id;


-- View clustering columns
SELECT
  table_name,
  clustering_ordinal_position,
  column_name
FROM `YOUR_PROJECT.YOUR_DATASET.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'fact_orders_optimized'
  AND clustering_ordinal_position IS NOT NULL
ORDER BY clustering_ordinal_position;


-- Check if queries are using partitions (in query plan)
-- Look for "pruned partitions" in the execution details


-- =============================================================================
-- STEP 6: Partition Expiration and Lifecycle
-- =============================================================================

-- Set partition expiration (auto-delete old data)
ALTER TABLE `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
SET OPTIONS (
  partition_expiration_days = 730  -- Keep 2 years of data
);


-- Drop a specific partition (manual cleanup)
-- Useful for GDPR deletion requests or data corrections
-- Note: BigQuery doesn't have DROP PARTITION; delete and reload

DELETE FROM `YOUR_PROJECT.YOUR_DATASET.fact_orders_optimized`
WHERE order_date BETWEEN '2023-01-01' AND '2023-01-31';


-- =============================================================================
-- STEP 7: Anti-Patterns to Avoid
-- =============================================================================

-- ANTI-PATTERN 1: Filtering on a function of the partition column
-- This PREVENTS partition pruning!

-- BAD: Function on partition column
SELECT * FROM fact_orders_optimized
WHERE EXTRACT(YEAR FROM order_date) = 2023;  -- Scans ALL partitions!

-- GOOD: Direct comparison
SELECT * FROM fact_orders_optimized
WHERE order_date >= '2023-01-01' AND order_date < '2024-01-01';


-- ANTI-PATTERN 2: Clustering on high-cardinality unique IDs
-- Little benefit, waste of resources

-- BAD: order_id is unique, no benefit to clustering
CREATE TABLE bad_example (...)
CLUSTER BY order_id;  -- Don't do this

-- GOOD: Cluster by columns you filter/group on
CREATE TABLE good_example (...)
CLUSTER BY customer_sk, product_category;


-- ANTI-PATTERN 3: Too many small partitions
-- Creates overhead, defeats the purpose

-- BAD: Hourly partitions when you query by day
PARTITION BY TIMESTAMP_TRUNC(event_time, HOUR);  -- 8760 partitions/year!

-- GOOD: Match partition granularity to query patterns
PARTITION BY DATE(event_time);  -- 365 partitions/year


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "I have a fact table with 1B rows. Common queries filter by:
--  - date range (always)
--  - customer_id (80% of queries)
--  - product_category (50% of queries)
--  - region (30% of queries)
--  Design the optimal partitioning and clustering strategy."
