# Module 1: BigQuery Fundamentals

Learn to explore, profile, and model data in BigQuery using Claude Code.

## 🎯 Learning Objectives

By the end of this module, you'll be able to:
- Explore BigQuery schemas using Claude Code
- Profile data quality and identify issues
- Create basic views and tables
- Write cost-conscious queries

## 📊 Dataset: Chicago Taxi Trips

We'll use the public Chicago taxi dataset - over 200 million trips!

```sql
-- Dataset location
bigquery-public-data.chicago_taxi_trips.taxi_trips
```

## 🧪 Exercises

### Exercise 1: Schema Exploration

**Goal**: Understand the structure of an unfamiliar dataset.

**Prompt to try:**
```
Explore the schema of bigquery-public-data.chicago_taxi_trips.taxi_trips
and explain what analytics questions this data could answer
```

**What Claude Code will do:**
1. Query INFORMATION_SCHEMA for column details
2. Sample data to understand content
3. Identify key fields and relationships

**Expected output**: A schema breakdown with data types, sample values, and potential use cases.

---

### Exercise 2: Data Profiling

**Goal**: Assess data quality before modeling.

**Prompt to try:**
```
Profile the Chicago taxi trips data for quality issues:
- NULL rates per column
- Cardinality of categorical fields
- Range of numeric fields
- Date coverage
```

**Key metrics to look for:**
- What percentage of trips have NULL pickup/dropoff locations?
- How many unique taxi companies exist?
- What's the date range of the data?

---

### Exercise 3: Create an Analytics View

**Goal**: Build a reusable summary view.

**Prompt to try:**
```
Create a view that summarizes Chicago taxi trips by:
- Year and month
- Company
- Payment type
Include total trips, total fare, average trip duration
```

**DDL pattern:**
```sql
CREATE OR REPLACE VIEW `your-project.dataset.taxi_monthly_summary` AS
SELECT ...
```

---

### Exercise 4: Cost-Aware Querying

**Goal**: Understand BigQuery pricing and write efficient queries.

**Prompt to try:**
```
I want to analyze taxi trips from 2023. How can I write this query
to minimize cost? The table has 200M+ rows.
```

**Concepts covered:**
- Partitioned tables and partition pruning
- SELECT only needed columns
- Using LIMIT during development
- Dry-run to estimate costs

## 📝 Key SQL Patterns

### Schema Exploration
```sql
-- Get column info
SELECT column_name, data_type, is_nullable
FROM `bigquery-public-data.chicago_taxi_trips.INFORMATION_SCHEMA.COLUMNS`
WHERE table_name = 'taxi_trips';

-- Sample data
SELECT * FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips` LIMIT 100;
```

### Data Profiling
```sql
-- NULL analysis
SELECT
  COUNT(*) AS total_rows,
  COUNTIF(pickup_latitude IS NULL) AS null_pickup_lat,
  COUNTIF(company IS NULL) AS null_company
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;

-- Cardinality
SELECT COUNT(DISTINCT company) AS unique_companies
FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`;
```

### Cost Estimation
```sql
-- Dry run (set in bq command or BigQuery UI)
-- Shows bytes to be processed without running
bq query --dry_run --nouse_legacy_sql \
  'SELECT * FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips`'
```

## ✅ Checklist

Before moving to Module 2, ensure you can:

- [ ] Explore a table's schema using INFORMATION_SCHEMA
- [ ] Profile data quality (NULLs, cardinality, ranges)
- [ ] Create a view with aggregations
- [ ] Estimate query cost before running
- [ ] Explain why SELECT * is expensive in BigQuery

## 🔗 Next Module

Ready for dimensional modeling? Continue to [Module 2: Dimensional Modeling](../02-dimensional-modeling/README.md)
