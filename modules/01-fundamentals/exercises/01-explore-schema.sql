-- Exercise 1: Schema Exploration
-- Goal: Understand the Chicago taxi trips dataset structure

-- =============================================================================
-- STEP 1: Get column metadata from INFORMATION_SCHEMA
-- =============================================================================
-- This query retrieves all column definitions without scanning the actual data
-- Cost: Free (metadata query)

SELECT
  column_name,
  data_type,
  is_nullable,
  is_partitioning_column
FROM `bigquery-public-data.chicago_taxi_trips.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'taxi_trips'
ORDER BY ordinal_position;


-- =============================================================================
-- STEP 2: Sample actual data
-- =============================================================================
-- LIMIT keeps this cheap - we're just getting a feel for the data
-- Cost: Minimal (scans only needed rows)

SELECT *
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
LIMIT 100;


-- =============================================================================
-- STEP 3: Understand categorical fields
-- =============================================================================
-- What are the distinct values for key dimensions?

-- Payment types
SELECT DISTINCT payment_type
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE payment_type IS NOT NULL;

-- Companies (top 20 by trip count)
SELECT
  company,
  COUNT(*) AS trip_count
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
GROUP BY company
ORDER BY trip_count DESC
LIMIT 20;


-- =============================================================================
-- STEP 4: Understand date range
-- =============================================================================
-- What time period does this dataset cover?

SELECT
  MIN(trip_start_timestamp) AS earliest_trip,
  MAX(trip_start_timestamp) AS latest_trip,
  DATE_DIFF(
    DATE(MAX(trip_start_timestamp)),
    DATE(MIN(trip_start_timestamp)),
    DAY
  ) AS days_of_data
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt in Claude Code:
--
-- "Based on the Chicago taxi schema, what analytics questions could a
--  city transportation department answer with this data?"
--
-- Claude will analyze the fields and suggest use cases like:
-- - Peak demand analysis
-- - Revenue by area
-- - Trip duration patterns
-- - Company performance comparison
