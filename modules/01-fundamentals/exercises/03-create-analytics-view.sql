-- Exercise 3: Create an Analytics View
-- Goal: Build a reusable summary for business reporting

-- =============================================================================
-- STEP 1: Design the aggregation
-- =============================================================================
-- Before creating a view, prototype the query to ensure correctness

SELECT
  -- Time dimensions
  EXTRACT(YEAR FROM trip_start_timestamp) AS trip_year,
  EXTRACT(MONTH FROM trip_start_timestamp) AS trip_month,

  -- Business dimensions
  COALESCE(company, 'Unknown') AS company,
  COALESCE(payment_type, 'Unknown') AS payment_type,

  -- Metrics
  COUNT(*) AS total_trips,
  SUM(fare) AS total_fare,
  SUM(tips) AS total_tips,
  SUM(fare + COALESCE(tips, 0) + COALESCE(tolls, 0) + COALESCE(extras, 0)) AS total_revenue,

  AVG(trip_seconds / 60.0) AS avg_trip_minutes,
  AVG(trip_miles) AS avg_trip_miles,

  -- Quality metrics
  COUNTIF(pickup_latitude IS NOT NULL) AS trips_with_location,
  ROUND(100.0 * COUNTIF(pickup_latitude IS NOT NULL) / COUNT(*), 2) AS pct_with_location

FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE trip_start_timestamp IS NOT NULL
GROUP BY trip_year, trip_month, company, payment_type
ORDER BY trip_year DESC, trip_month DESC, total_trips DESC
LIMIT 100;


-- =============================================================================
-- STEP 2: Create the view
-- =============================================================================
-- Note: Replace YOUR_PROJECT.YOUR_DATASET with your actual project/dataset
-- Views don't store data - they're just saved queries

CREATE OR REPLACE VIEW `YOUR_PROJECT.YOUR_DATASET.v_taxi_monthly_summary` AS
SELECT
  -- Time dimensions
  EXTRACT(YEAR FROM trip_start_timestamp) AS trip_year,
  EXTRACT(MONTH FROM trip_start_timestamp) AS trip_month,
  DATE_TRUNC(DATE(trip_start_timestamp), MONTH) AS trip_month_date,

  -- Business dimensions
  COALESCE(company, 'Unknown') AS company,
  COALESCE(payment_type, 'Unknown') AS payment_type,

  -- Metrics
  COUNT(*) AS total_trips,
  SUM(fare) AS total_fare,
  SUM(tips) AS total_tips,
  SUM(fare + COALESCE(tips, 0) + COALESCE(tolls, 0) + COALESCE(extras, 0)) AS total_revenue,

  AVG(trip_seconds / 60.0) AS avg_trip_minutes,
  AVG(trip_miles) AS avg_trip_miles,

  -- Quality metrics
  COUNTIF(pickup_latitude IS NOT NULL) AS trips_with_location,
  ROUND(100.0 * COUNTIF(pickup_latitude IS NOT NULL) / COUNT(*), 2) AS pct_with_location

FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE trip_start_timestamp IS NOT NULL
GROUP BY trip_year, trip_month, trip_month_date, company, payment_type;


-- =============================================================================
-- STEP 3: Query the view
-- =============================================================================
-- Now analysts can use simple queries on the view

-- Top companies by revenue in 2023
SELECT
  company,
  SUM(total_trips) AS trips,
  SUM(total_revenue) AS revenue
FROM `YOUR_PROJECT.YOUR_DATASET.v_taxi_monthly_summary`
WHERE trip_year = 2023
GROUP BY company
ORDER BY revenue DESC
LIMIT 10;

-- Monthly trend for cash vs card payments
SELECT
  trip_month_date,
  payment_type,
  SUM(total_trips) AS trips
FROM `YOUR_PROJECT.YOUR_DATASET.v_taxi_monthly_summary`
WHERE trip_year >= 2020
  AND payment_type IN ('Cash', 'Credit Card')
GROUP BY trip_month_date, payment_type
ORDER BY trip_month_date;


-- =============================================================================
-- STEP 4: Materialized view alternative
-- =============================================================================
-- For frequently-queried aggregations, consider a materialized view
-- This stores precomputed results for faster queries
-- Note: Has some restrictions on what SQL features can be used

CREATE MATERIALIZED VIEW `YOUR_PROJECT.YOUR_DATASET.mv_taxi_daily_summary`
OPTIONS (
  enable_refresh = true,
  refresh_interval_minutes = 1440  -- Refresh daily
)
AS
SELECT
  DATE(trip_start_timestamp) AS trip_date,
  COALESCE(company, 'Unknown') AS company,
  COUNT(*) AS total_trips,
  SUM(fare) AS total_fare
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`
WHERE trip_start_timestamp IS NOT NULL
GROUP BY trip_date, company;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Create a view that shows taxi trip patterns by hour of day and day of week,
--  so we can identify peak demand times."
--
-- Claude will create a view with:
-- - EXTRACT(HOUR FROM ...) and EXTRACT(DAYOFWEEK FROM ...)
-- - Aggregations for trips, average fare, average wait time
-- - Useful for demand forecasting
