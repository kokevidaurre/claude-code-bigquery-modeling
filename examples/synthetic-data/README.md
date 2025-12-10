# Synthetic E-commerce Dataset Generator

Generate realistic e-commerce data for practicing data modeling patterns.

## 🎯 Purpose

This generator creates sample data for:
- Dimensional modeling exercises
- SCD Type 2 implementation
- Partitioning and clustering tests
- ETL development and testing

## 📊 Generated Tables

| Table | Rows | Description |
|-------|------|-------------|
| `stg_customers` | ~1,000 | Customer master data |
| `stg_products` | ~500 | Product catalog |
| `stg_orders` | ~50,000 | Order headers |
| `stg_order_items` | ~150,000 | Order line items |

## 🚀 Usage

### Option 1: Run in BigQuery Console

Copy the SQL from `generate_data.sql` and run in BigQuery console.

### Option 2: Use with bq CLI

```bash
# Set your project and dataset
export PROJECT_ID=your-project
export DATASET_ID=ecommerce_staging

# Create dataset
bq mk --dataset ${PROJECT_ID}:${DATASET_ID}

# Run generator
bq query --use_legacy_sql=false < generate_data.sql
```

### Option 3: Ask Claude Code

```
Generate synthetic e-commerce data in my BigQuery project.
Use dataset: my-project.ecommerce_staging
Create ~1000 customers, ~500 products, and ~50000 orders
```

## 📁 Files

- `generate_data.sql` - Main data generator script
- `data_dictionary.md` - Column definitions and business rules

## 🔄 Generating Changes for SCD Testing

To test SCD Type 2 patterns, run the `generate_changes.sql` script after initial load. This simulates:

- Customer address changes
- Customer segment upgrades/downgrades
- Product price changes
- New customers and products

```bash
# Run day 2 changes
bq query --use_legacy_sql=false < generate_changes.sql
```
