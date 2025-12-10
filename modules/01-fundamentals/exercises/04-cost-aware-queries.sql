-- Exercise 4: Cost-Aware Querying
-- Goal: Write efficient queries that minimize BigQuery costs

-- =============================================================================
-- UNDERSTANDING BIGQUERY PRICING
-- =============================================================================
-- BigQuery charges for:
-- 1. Storage: ~$0.02/GB/month (active), ~$0.01/GB/month (long-term)
-- 2. Queries: ~$5/TB scanned (on-demand pricing)
--
-- Key insight: You pay for data SCANNED, not data RETURNED
-- A query that scans 100GB but returns 10 rows still costs for 100GB


-- =============================================================================
-- ANTI-PATTERN: SELECT *
-- =============================================================================
-- This scans ALL columns - very expensive!
-- Chicago taxi table: ~70GB, so this costs ~$0.35 per run

-- DON'T DO THIS:
SELECT *
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE EXTRACT(YEAR FROM trip_start_timestamp) = 2023;


-- =============================================================================
-- BEST PRACTICE 1: Select only needed columns
-- =============================================================================
-- Select specific columns to dramatically reduce bytes scanned
-- This might scan only ~5GB instead of 70GB

SELECT
  trip_start_timestamp,
  trip_seconds,
  trip_miles,
  fare
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE EXTRACT(YEAR FROM trip_start_timestamp) = 2023;


-- =============================================================================
-- BEST PRACTICE 2: Use partitioned tables correctly
-- =============================================================================
-- The taxi table is NOT partitioned, but many production tables are
-- When a table IS partitioned by date, filter on the partition column

-- Example with a partitioned table (hypothetical):
-- This scans only the 2023 partition, not the entire table
SELECT trip_id, fare
FROM `project.dataset.partitioned_trips`
WHERE trip_date BETWEEN '2023-01-01' AND '2023-12-31';

-- IMPORTANT: The filter must be on the partition column directly
-- This WON'T benefit from partition pruning:
SELECT trip_id, fare
FROM `project.dataset.partitioned_trips`
WHERE EXTRACT(YEAR FROM trip_date) = 2023;  -- Function prevents pruning!


-- =============================================================================
-- BEST PRACTICE 3: Use LIMIT during development
-- =============================================================================
-- When exploring, add LIMIT to reduce scanned data
-- Note: BigQuery may still scan more than LIMIT rows, but much less than full table

SELECT
  company,
  payment_type,
  fare
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
LIMIT 1000;


-- =============================================================================
-- BEST PRACTICE 4: Use DRY RUN to estimate cost
-- =============================================================================
-- Before running expensive queries, check the cost

-- In bq CLI:
-- bq query --dry_run --nouse_legacy_sql 'YOUR_QUERY_HERE'

-- In BigQuery UI:
-- Click the validator to see "This query will process X bytes"

-- Example output:
-- Query successfully validated. Assuming the tables are not modified,
-- running this query will process 73728954368 bytes of data.
-- (73.7 GB = ~$0.37 at $5/TB)


-- =============================================================================
-- BEST PRACTICE 5: Use approximate functions for large datasets
-- =============================================================================
-- Approximate functions are faster and can be cheaper

-- Exact distinct count (slower)
SELECT COUNT(DISTINCT taxi_id) AS exact_count
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;

-- Approximate distinct count (faster, ~1% error)
SELECT APPROX_COUNT_DISTINCT(taxi_id) AS approx_count
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;

-- Approximate quantiles instead of exact
SELECT
  APPROX_QUANTILES(fare, 100)[OFFSET(50)] AS median_fare,
  APPROX_QUANTILES(fare, 100)[OFFSET(90)] AS p90_fare
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- BEST PRACTICE 6: Cache and reuse results
-- =============================================================================
-- BigQuery caches query results for 24 hours (free to query cache)
-- To ensure cache hit, run identical queries

-- First run: Scans data, costs money
SELECT COUNT(*) FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;

-- Second run (within 24h, same query): Cache hit, FREE
SELECT COUNT(*) FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- COST COMPARISON EXAMPLE
-- =============================================================================
-- Let's compare the cost of different approaches

-- Approach 1: Naive (EXPENSIVE)
-- Scans entire table, uses SELECT *, no filters
-- Estimated: ~70GB = $0.35
SELECT *
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE company = 'Flash Cab';

-- Approach 2: Optimized (CHEAPER)
-- Selects only needed columns
-- Estimated: ~10GB = $0.05
SELECT
  trip_start_timestamp,
  fare,
  tips,
  trip_miles
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE company = 'Flash Cab';

-- Savings: 85% cost reduction!


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "I need to find the average fare by company for all of 2023.
--  What's the most cost-efficient way to write this query?
--  Estimate the cost."
--
-- Claude will:
-- 1. Select only needed columns (company, fare, timestamp)
-- 2. Use efficient date filtering
-- 3. Estimate bytes scanned
-- 4. Calculate approximate cost
