-- Exercise 2: Data Profiling
-- Goal: Assess data quality before modeling decisions

-- =============================================================================
-- STEP 1: Row count and basic stats
-- =============================================================================
-- Always start by understanding the scale

SELECT
  COUNT(*) AS total_rows,
  COUNT(DISTINCT unique_key) AS unique_keys,
  -- Check if unique_key is actually unique
  COUNT(*) - COUNT(DISTINCT unique_key) AS duplicate_keys
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- STEP 2: NULL Analysis
-- =============================================================================
-- Critical for understanding data completeness
-- High NULL rates may indicate data quality issues or optional fields

SELECT
  COUNT(*) AS total_rows,

  -- Identifiers
  ROUND(100.0 * COUNTIF(unique_key IS NULL) / COUNT(*), 2) AS pct_null_unique_key,
  ROUND(100.0 * COUNTIF(taxi_id IS NULL) / COUNT(*), 2) AS pct_null_taxi_id,

  -- Location data
  ROUND(100.0 * COUNTIF(pickup_latitude IS NULL) / COUNT(*), 2) AS pct_null_pickup_lat,
  ROUND(100.0 * COUNTIF(pickup_longitude IS NULL) / COUNT(*), 2) AS pct_null_pickup_lng,
  ROUND(100.0 * COUNTIF(dropoff_latitude IS NULL) / COUNT(*), 2) AS pct_null_dropoff_lat,
  ROUND(100.0 * COUNTIF(pickup_community_area IS NULL) / COUNT(*), 2) AS pct_null_pickup_area,

  -- Trip details
  ROUND(100.0 * COUNTIF(trip_seconds IS NULL) / COUNT(*), 2) AS pct_null_trip_seconds,
  ROUND(100.0 * COUNTIF(trip_miles IS NULL) / COUNT(*), 2) AS pct_null_trip_miles,

  -- Financials
  ROUND(100.0 * COUNTIF(fare IS NULL) / COUNT(*), 2) AS pct_null_fare,
  ROUND(100.0 * COUNTIF(tips IS NULL) / COUNT(*), 2) AS pct_null_tips,

  -- Categoricals
  ROUND(100.0 * COUNTIF(company IS NULL) / COUNT(*), 2) AS pct_null_company,
  ROUND(100.0 * COUNTIF(payment_type IS NULL) / COUNT(*), 2) AS pct_null_payment_type

FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- STEP 3: Cardinality Analysis
-- =============================================================================
-- Understanding cardinality helps with:
-- - Choosing clustering columns (medium cardinality is best)
-- - Identifying dimension vs fact table candidates
-- - Spotting data issues (unexpected cardinality)

SELECT
  COUNT(DISTINCT taxi_id) AS unique_taxis,
  COUNT(DISTINCT company) AS unique_companies,
  COUNT(DISTINCT payment_type) AS unique_payment_types,
  COUNT(DISTINCT pickup_community_area) AS unique_pickup_areas,
  COUNT(DISTINCT dropoff_community_area) AS unique_dropoff_areas,
  COUNT(DISTINCT DATE(trip_start_timestamp)) AS unique_dates
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;


-- =============================================================================
-- STEP 4: Numeric Range Analysis
-- =============================================================================
-- Identify outliers and understand value distributions

SELECT
  -- Trip duration (seconds)
  MIN(trip_seconds) AS min_trip_seconds,
  MAX(trip_seconds) AS max_trip_seconds,
  AVG(trip_seconds) AS avg_trip_seconds,
  APPROX_QUANTILES(trip_seconds, 100)[OFFSET(50)] AS median_trip_seconds,

  -- Trip distance
  MIN(trip_miles) AS min_miles,
  MAX(trip_miles) AS max_miles,
  AVG(trip_miles) AS avg_miles,

  -- Fare
  MIN(fare) AS min_fare,
  MAX(fare) AS max_fare,
  AVG(fare) AS avg_fare

FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE trip_seconds > 0 AND trip_miles > 0 AND fare > 0;


-- =============================================================================
-- STEP 5: Outlier Detection
-- =============================================================================
-- Find suspicious data points that may need filtering

-- Trips with unusually high values
SELECT
  unique_key,
  trip_start_timestamp,
  trip_seconds,
  trip_miles,
  fare,
  tips
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE trip_seconds > 86400  -- More than 24 hours
   OR trip_miles > 500      -- More than 500 miles
   OR fare > 1000           -- More than $1000
LIMIT 100;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Based on this data profile, what data quality rules should we
--  implement before using this data for analytics?"
--
-- Claude will suggest rules like:
-- - Filter trips with NULL coordinates
-- - Exclude trips with 0 or negative duration
-- - Cap extreme fare values or investigate them
-- - Handle missing company names
