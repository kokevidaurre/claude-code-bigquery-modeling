-- Exercise 1: Star Schema Design
-- Goal: Design a complete star schema for e-commerce analytics

-- =============================================================================
-- STEP 1: UNDERSTAND THE BUSINESS REQUIREMENTS
-- =============================================================================
-- An e-commerce company wants to analyze:
-- - Revenue trends over time
-- - Best-selling products and categories
-- - Customer purchasing behavior
-- - Performance by fulfillment channel
--
-- They need to slice and dice by:
-- - Time (day, week, month, quarter, year)
-- - Customer (segment, geography)
-- - Product (category, brand, price tier)
-- - Channel (online, store, marketplace)


-- =============================================================================
-- STEP 2: IDENTIFY THE GRAIN
-- =============================================================================
-- The grain is the level of detail for each fact table row.
-- For order analytics, we have choices:
--
-- Option A: One row per ORDER
--   - Simpler, fewer rows
--   - Can't analyze individual products
--   - Grain: order_id
--
-- Option B: One row per ORDER LINE (Recommended)
--   - More detail, more rows
--   - Can analyze product-level patterns
--   - Grain: order_id + line_number
--
-- We'll use Option B for maximum analytical flexibility


-- =============================================================================
-- STEP 3: IDENTIFY DIMENSIONS
-- =============================================================================
-- From the requirements, we identify these dimensions:

-- dim_date: When did the order happen?
--   Attributes: date, day_of_week, month, quarter, year, is_holiday, etc.
--   Grain: One row per calendar day

-- dim_customer: Who placed the order?
--   Attributes: name, email, segment, city, state, country, etc.
--   Grain: One row per customer

-- dim_product: What was ordered?
--   Attributes: name, category, brand, price_tier, etc.
--   Grain: One row per product

-- dim_channel: How was the order placed?
--   Attributes: channel_type (online/store/marketplace), platform, etc.
--   Grain: One row per channel


-- =============================================================================
-- STEP 4: IDENTIFY FACTS (MEASURES)
-- =============================================================================
-- Measures are the numeric values we want to aggregate:

-- Additive measures (can sum across all dimensions):
--   quantity, revenue, discount_amount, tax_amount, shipping_cost

-- Semi-additive measures (can sum across some dimensions):
--   inventory_level (can't sum across time - use snapshot)

-- Non-additive measures (can't sum, must average or count):
--   unit_price, margin_percent


-- =============================================================================
-- STEP 5: THE STAR SCHEMA DIAGRAM
-- =============================================================================
/*
                        ┌─────────────────┐
                        │    dim_date     │
                        │─────────────────│
                        │ date_sk (PK)    │
                        │ full_date       │
                        │ year            │
                        │ quarter         │
                        │ month           │
                        │ day_of_week     │
                        │ is_weekend      │
                        │ is_holiday      │
                        └────────┬────────┘
                                 │
┌─────────────────┐    ┌────────▼────────┐    ┌─────────────────┐
│  dim_customer   │    │ fact_order_lines │    │  dim_product    │
│─────────────────│    │─────────────────│    │─────────────────│
│ customer_sk (PK)│◄───│ customer_sk (FK)│    │ product_sk (PK) │
│ customer_id     │    │ product_sk (FK) │───►│ product_id      │
│ name            │    │ date_sk (FK)    │    │ product_name    │
│ email           │    │ channel_sk (FK) │    │ category        │
│ segment         │    │─────────────────│    │ brand           │
│ city            │    │ order_id        │    │ price_tier      │
│ state           │    │ line_number     │    └─────────────────┘
│ country         │    │ quantity        │
└─────────────────┘    │ unit_price      │    ┌─────────────────┐
                       │ discount_amount │    │  dim_channel    │
                       │ line_total      │    │─────────────────│
                       │ tax_amount      │    │ channel_sk (PK) │
                       └────────┬────────┘    │ channel_type    │
                                │             │ platform        │
                                └────────────►│ sub_channel     │
                                              └─────────────────┘
*/


-- =============================================================================
-- STEP 6: CREATE DIMENSION DDL
-- =============================================================================

-- Date dimension (often pre-populated for 10+ years)
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_date` (
  date_sk INT64 NOT NULL,          -- YYYYMMDD format, e.g., 20231225
  full_date DATE NOT NULL,

  -- Standard calendar attributes
  year INT64,
  quarter INT64,
  month INT64,
  month_name STRING,
  week_of_year INT64,
  day_of_month INT64,
  day_of_week INT64,               -- 1=Sunday, 7=Saturday
  day_name STRING,

  -- Useful flags
  is_weekend BOOL,
  is_holiday BOOL,
  holiday_name STRING,

  -- For time-series queries
  days_ago INT64,
  weeks_ago INT64,
  months_ago INT64
);


-- Customer dimension
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_customer` (
  customer_sk INT64 NOT NULL,       -- Surrogate key
  customer_id STRING NOT NULL,      -- Natural key from source

  -- Descriptive attributes
  first_name STRING,
  last_name STRING,
  email STRING,
  phone STRING,

  -- Geographic attributes
  address_line1 STRING,
  city STRING,
  state STRING,
  postal_code STRING,
  country STRING,

  -- Analytical attributes
  customer_segment STRING,          -- e.g., 'Premium', 'Standard', 'New'
  acquisition_channel STRING,       -- e.g., 'Organic', 'Paid', 'Referral'
  first_order_date DATE,
  lifetime_order_count INT64,
  lifetime_revenue NUMERIC,

  -- SCD metadata (covered in Module 3)
  effective_date DATE,
  expiration_date DATE,
  is_current BOOL,

  -- ETL metadata
  source_system STRING,
  loaded_at TIMESTAMP
);


-- Product dimension
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_product` (
  product_sk INT64 NOT NULL,        -- Surrogate key
  product_id STRING NOT NULL,       -- Natural key (SKU)

  -- Descriptive attributes
  product_name STRING,
  description STRING,
  brand STRING,

  -- Hierarchy
  category_l1 STRING,               -- e.g., 'Electronics'
  category_l2 STRING,               -- e.g., 'Phones'
  category_l3 STRING,               -- e.g., 'Smartphones'

  -- Product attributes
  unit_cost NUMERIC,
  standard_price NUMERIC,
  price_tier STRING,                -- e.g., 'Budget', 'Mid', 'Premium'
  weight_kg NUMERIC,
  is_active BOOL,

  -- SCD metadata
  effective_date DATE,
  expiration_date DATE,
  is_current BOOL,

  -- ETL metadata
  source_system STRING,
  loaded_at TIMESTAMP
);


-- Channel dimension
CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.dim_channel` (
  channel_sk INT64 NOT NULL,        -- Surrogate key
  channel_id STRING NOT NULL,       -- Natural key

  channel_type STRING,              -- 'Online', 'Store', 'Marketplace'
  platform STRING,                  -- 'Web', 'iOS App', 'Android App', 'Physical'
  sub_channel STRING,               -- 'Direct', 'Amazon', 'eBay', etc.

  is_active BOOL,
  loaded_at TIMESTAMP
);


-- =============================================================================
-- STEP 7: CREATE FACT TABLE DDL
-- =============================================================================

CREATE OR REPLACE TABLE `YOUR_PROJECT.YOUR_DATASET.fact_order_lines` (
  -- Degenerate dimensions (no separate table needed)
  order_id STRING NOT NULL,
  line_number INT64 NOT NULL,

  -- Foreign keys to dimensions
  customer_sk INT64 NOT NULL,
  product_sk INT64 NOT NULL,
  order_date_sk INT64 NOT NULL,
  channel_sk INT64 NOT NULL,

  -- For partitioning (denormalized from dim_date)
  order_date DATE NOT NULL,

  -- Measures
  quantity INT64,
  unit_price NUMERIC,
  discount_percent NUMERIC,
  discount_amount NUMERIC,
  line_total NUMERIC,
  tax_amount NUMERIC,
  shipping_cost NUMERIC,

  -- ETL metadata
  source_order_created_at TIMESTAMP,
  loaded_at TIMESTAMP
)
PARTITION BY DATE_TRUNC(order_date, MONTH)
CLUSTER BY customer_sk, product_sk;


-- =============================================================================
-- CHALLENGE: Ask Claude Code
-- =============================================================================
-- Try this prompt:
--
-- "Review this star schema design and suggest improvements.
--  Consider: query patterns, data volume, and BigQuery best practices."
--
-- Claude might suggest:
-- - Additional clustering columns
-- - Junk dimensions for low-cardinality flags
-- - Bridge tables for many-to-many relationships
-- - Aggregate fact tables for common queries
