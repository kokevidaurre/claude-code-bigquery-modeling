# Module 3: Advanced Patterns

Production-ready patterns for scale, history tracking, and query optimization.

## 🎯 Learning Objectives

By the end of this module, you'll be able to:
- Implement Slowly Changing Dimensions (SCD Types 1, 2, 3)
- Design partitioning strategies for large tables
- Use clustering to optimize query performance
- Model hierarchical data with nested/repeated fields
- Build incremental ETL patterns

## 📐 Topics Covered

### 1. Slowly Changing Dimensions (SCDs)

How do you handle changes to dimension data over time?

| Type | Description | Use Case |
|------|-------------|----------|
| **Type 1** | Overwrite old value | Minor corrections, no history needed |
| **Type 2** | Add new row, track history | Full audit trail required |
| **Type 3** | Add column for previous value | Limited history (current + previous) |

### 2. Partitioning Strategies

BigQuery partitioning reduces query costs by scanning only relevant data.

| Strategy | When to Use |
|----------|-------------|
| **Time-based** | Most common; filter by date range |
| **Integer range** | Partition by ID ranges |
| **Ingestion time** | When source has no timestamp |

### 3. Clustering

Clustering sorts data within partitions for faster filtering.

| Good Candidates | Poor Candidates |
|-----------------|-----------------|
| Customer ID | Unique IDs (too high cardinality) |
| Product category | Boolean flags (too low cardinality) |
| Region/Country | Columns rarely filtered |

### 4. Nested and Repeated Fields

BigQuery supports arrays and structs for denormalized modeling.

```sql
-- Instead of a separate order_items table:
STRUCT<item_id STRING, quantity INT64, price NUMERIC>
ARRAY<STRUCT<...>> AS line_items
```

## 🧪 Exercises

### Exercise 1: SCD Type 2 Implementation

**Goal**: Track full history of customer attribute changes.

**Prompt to try:**
```
Implement SCD Type 2 for dim_customer in BigQuery.
Handle: inserts, updates, and maintaining history.
Include effective_date, expiration_date, and is_current flag.
```

---

### Exercise 2: Partitioning and Clustering

**Goal**: Optimize a fact table for common query patterns.

**Prompt to try:**
```
Design partitioning and clustering for fact_order_lines.
Common queries filter by: date range, customer, product category.
Table has 500M rows, 10M rows added per month.
```

---

### Exercise 3: Nested Structures

**Goal**: Model order data with nested line items.

**Prompt to try:**
```
Create a denormalized orders table with nested line_items array.
Compare query patterns vs. normalized fact_order_lines approach.
```

---

### Exercise 4: Incremental ETL

**Goal**: Build efficient incremental loads.

**Prompt to try:**
```
Design an incremental ETL pattern for fact_order_lines.
Use MERGE for upserts, handle late-arriving data.
Partition-prune for efficiency.
```

## 📝 Key Concepts

### SCD Type 2 Table Structure
```sql
CREATE TABLE dim_customer_scd2 (
  customer_sk INT64,           -- Surrogate key (unique per version)
  customer_id STRING,          -- Natural key (same across versions)

  -- Tracked attributes
  email STRING,
  customer_segment STRING,
  city STRING,

  -- SCD metadata
  effective_date DATE,         -- When this version became active
  expiration_date DATE,        -- When this version was superseded
  is_current BOOL,             -- TRUE for latest version

  -- Change tracking
  change_hash STRING,          -- Hash of tracked columns
  change_type STRING           -- 'INSERT', 'UPDATE', 'DELETE'
);
```

### Partitioning Syntax
```sql
CREATE TABLE fact_sales (...)
PARTITION BY DATE_TRUNC(sale_date, MONTH)   -- Monthly partitions
PARTITION BY RANGE_BUCKET(customer_id, GENERATE_ARRAY(0, 1000000, 1000))  -- Range
PARTITION BY _PARTITIONTIME                  -- Ingestion time
```

### Clustering Syntax
```sql
CREATE TABLE fact_sales (...)
PARTITION BY DATE_TRUNC(sale_date, MONTH)
CLUSTER BY customer_id, product_category;  -- Up to 4 columns
```

### Nested/Repeated Fields
```sql
CREATE TABLE orders_nested (
  order_id STRING,
  customer STRUCT<
    id STRING,
    name STRING,
    email STRING
  >,
  line_items ARRAY<STRUCT<
    product_id STRING,
    quantity INT64,
    price NUMERIC
  >>
);
```

## ✅ Checklist

After completing this module, ensure you can:

- [ ] Explain when to use SCD Type 1 vs 2 vs 3
- [ ] Implement SCD Type 2 with proper versioning
- [ ] Choose partitioning strategy based on query patterns
- [ ] Select clustering columns for optimal performance
- [ ] Write queries that leverage partitioning/clustering
- [ ] Model data with nested/repeated structures
- [ ] Build incremental ETL with MERGE statements

## 🔗 Additional Resources

- [BigQuery Partitioned Tables](https://cloud.google.com/bigquery/docs/partitioned-tables)
- [BigQuery Clustered Tables](https://cloud.google.com/bigquery/docs/clustered-tables)
- [Kimball SCD Techniques](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/type-2/)
