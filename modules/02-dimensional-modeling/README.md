# Module 2: Dimensional Modeling

Build a proper analytics data warehouse using star schema patterns.

## 🎯 Learning Objectives

By the end of this module, you'll be able to:
- Design star schemas for analytics workloads
- Distinguish between fact and dimension tables
- Implement surrogate keys correctly
- Define appropriate grain for fact tables
- Create conformed dimensions

## 📐 What is Dimensional Modeling?

Dimensional modeling organizes data for **analytical queries** (as opposed to OLTP/transactional systems). The core pattern is the **star schema**:

```
                    ┌──────────────┐
                    │ dim_customer │
                    └──────┬───────┘
                           │
┌──────────────┐    ┌──────▼───────┐    ┌──────────────┐
│  dim_product │────│  fact_orders │────│   dim_date   │
└──────────────┘    └──────┬───────┘    └──────────────┘
                           │
                    ┌──────▼───────┐
                    │  dim_store   │
                    └──────────────┘
```

## 🔑 Key Concepts

### Fact Tables
- Contain **measurements** (metrics you can add up)
- Examples: order_amount, quantity, trip_fare
- Typically have many foreign keys to dimensions
- Grain = level of detail (one row = one order line item)

### Dimension Tables
- Contain **descriptive attributes** (things you filter/group by)
- Examples: customer_name, product_category, store_city
- Use surrogate keys (integer IDs) as primary keys
- Relatively small compared to fact tables

### Surrogate Keys
- Synthetic integer keys (1, 2, 3...)
- Better than natural keys (email, SKU) because:
  - Consistent size and type
  - Never change
  - Handle "unknown" and "not applicable" cases
  - Support slowly changing dimensions (Module 3)

## 📊 Dataset: Synthetic E-commerce

We'll build a star schema for an e-commerce company tracking orders.

**Business Questions to Answer:**
- Revenue by product category and region over time
- Customer purchase patterns and lifetime value
- Sales performance by store and channel
- Inventory movement analysis

## 🧪 Exercises

### Exercise 1: Identify Facts and Dimensions

**Goal**: Analyze requirements and classify entities.

**Scenario**: An e-commerce company has:
- Customers placing orders
- Orders containing multiple products
- Products in categories
- Stores/warehouses fulfilling orders
- Sales happening over time

**Prompt to try:**
```
Help me design a star schema for e-commerce order analytics.
I need to track: revenue, quantity sold, shipping costs.
I need to analyze by: customer, product, store, and time.
```

---

### Exercise 2: Design Dimension Tables

**Goal**: Create dimension DDL with surrogate keys.

**Prompt to try:**
```
Create the DDL for a customer dimension table in BigQuery.
Include surrogate key, natural key, and descriptive attributes.
Handle unknown customers with a default row.
```

---

### Exercise 3: Design the Fact Table

**Goal**: Define grain and create fact DDL.

**Prompt to try:**
```
Create a fact_order_lines table with grain of one row per order line item.
Include foreign keys to customer, product, date, and store dimensions.
Include measures: quantity, unit_price, discount, line_total.
Partition by order_date for query performance.
```

---

### Exercise 4: Load Data with Lookups

**Goal**: Write ETL to populate the star schema.

**Prompt to try:**
```
Write SQL to load fact_order_lines from a staging table.
Look up surrogate keys from dimension tables.
Handle cases where dimension values don't exist (use -1 for unknown).
```

## 📝 Key DDL Patterns

### Dimension Table Pattern
```sql
CREATE TABLE `project.dataset.dim_customer` (
  -- Surrogate key
  customer_sk INT64 NOT NULL,

  -- Natural key (from source system)
  customer_id STRING NOT NULL,

  -- Descriptive attributes
  customer_name STRING,
  email STRING,
  segment STRING,
  city STRING,
  state STRING,
  country STRING,

  -- Metadata
  effective_date DATE,
  is_current BOOL,
  source_system STRING,
  loaded_at TIMESTAMP
);

-- Always have an "unknown" row
INSERT INTO `project.dataset.dim_customer` VALUES
  (-1, 'UNKNOWN', 'Unknown Customer', NULL, 'Unknown', 'Unknown', NULL, NULL,
   '1900-01-01', TRUE, 'SYSTEM', CURRENT_TIMESTAMP());
```

### Fact Table Pattern
```sql
CREATE TABLE `project.dataset.fact_order_lines` (
  -- Degenerate dimension (no separate table needed)
  order_id STRING NOT NULL,
  line_number INT64 NOT NULL,

  -- Foreign keys to dimensions
  customer_sk INT64 NOT NULL,  -- FK to dim_customer
  product_sk INT64 NOT NULL,   -- FK to dim_product
  store_sk INT64 NOT NULL,     -- FK to dim_store
  order_date_sk INT64 NOT NULL, -- FK to dim_date

  -- Measures
  quantity INT64,
  unit_price NUMERIC,
  discount_amount NUMERIC,
  line_total NUMERIC,
  tax_amount NUMERIC,

  -- Metadata
  loaded_at TIMESTAMP
)
PARTITION BY DATE_TRUNC(order_date, MONTH)
CLUSTER BY customer_sk, product_sk;
```

### Date Dimension Pattern
```sql
CREATE TABLE `project.dataset.dim_date` (
  date_sk INT64 NOT NULL,        -- YYYYMMDD format
  full_date DATE NOT NULL,

  -- Calendar attributes
  year INT64,
  quarter INT64,
  month INT64,
  month_name STRING,
  week_of_year INT64,
  day_of_month INT64,
  day_of_week INT64,
  day_name STRING,

  -- Fiscal calendar (customize per business)
  fiscal_year INT64,
  fiscal_quarter INT64,

  -- Flags
  is_weekend BOOL,
  is_holiday BOOL,
  holiday_name STRING
);
```

## ✅ Checklist

Before moving to Module 3, ensure you can:

- [ ] Explain the difference between facts and dimensions
- [ ] Design a star schema from business requirements
- [ ] Create dimension tables with surrogate keys
- [ ] Define appropriate grain for fact tables
- [ ] Write ETL that performs dimension lookups
- [ ] Handle missing dimension values gracefully

## 🔗 Next Module

Ready for advanced patterns? Continue to [Module 3: Advanced Patterns](../03-advanced-patterns/README.md)
