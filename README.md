# Using Claude Code for BigQuery Data Modeling

Learn data modeling patterns in BigQuery through hands-on examples with Claude Code.

## 🎯 What You'll Learn

| Module | Topics | Dataset |
|--------|--------|---------|
| **01 - Fundamentals** | Schemas, data types, exploration, basic queries | Public: Chicago Taxi |
| **02 - Dimensional Modeling** | Star schema, facts, dimensions, surrogate keys | Synthetic: E-commerce |
| **03 - Advanced Patterns** | SCDs, partitioning, clustering, nested fields | Both |

## 🚀 Quick Start

### Prerequisites

```bash
# 1. Google Cloud CLI with BigQuery
gcloud auth application-default login

# 2. Claude Code
npm install -g @anthropic-ai/claude-code

# 3. Verify access to public datasets
bq query --nouse_legacy_sql 'SELECT COUNT(*) FROM `bigquery-public-data.chicago_taxi_trips.taxi_trips` LIMIT 1'
```

### Start Learning

```bash
# Clone and navigate
git clone https://github.com/kokevidaurre/claude-code-bigquery-modeling.git
cd claude-code-bigquery-modeling

# Start Claude Code
claude

# Try your first prompt:
# "Explore the Chicago taxi trips schema and suggest how to model it for analytics"
```

## 📚 Module Overview

### Module 1: BigQuery Fundamentals

Start here if you're new to BigQuery or want to practice exploration with Claude Code.

**Key Prompts to Try:**
```
"Show me the schema of bigquery-public-data.chicago_taxi_trips.taxi_trips"
"What are the data quality issues in this table?"
"Create a summary view of trips by company and payment type"
```

**You'll Learn:**
- Schema exploration techniques
- Data profiling and quality assessment
- Basic view creation
- Cost-aware querying

### Module 2: Dimensional Modeling

Build a proper analytics data warehouse using star schema patterns.

**Key Prompts to Try:**
```
"Design a star schema for e-commerce order analytics"
"Create dimension tables with surrogate keys for the customer data"
"Build a fact table that tracks order line items"
```

**You'll Learn:**
- Fact vs dimension tables
- Surrogate keys and why they matter
- Conformed dimensions
- Grain definition

### Module 3: Advanced Patterns

Production-ready patterns for scale and maintainability.

**Key Prompts to Try:**
```
"Implement SCD Type 2 for customer dimension"
"Partition and cluster this fact table for optimal query performance"
"Model this hierarchical data using nested/repeated fields"
```

**You'll Learn:**
- Slowly Changing Dimensions (SCD Types 1, 2, 3)
- Partitioning strategies (time, integer range, ingestion)
- Clustering for query optimization
- STRUCT and ARRAY for denormalization

## 🛠️ Working with Claude Code

### Effective Prompts for Modeling

| Task | Example Prompt |
|------|----------------|
| **Explore** | "Analyze the schema of [table] and identify modeling opportunities" |
| **Design** | "Design a [star/snowflake] schema for [use case]" |
| **Implement** | "Create DDL for [table] with [partitioning/clustering]" |
| **Validate** | "Check referential integrity between [fact] and [dimension]" |
| **Optimize** | "Suggest partitioning strategy for this table with [X] rows/day" |

### Cost-Conscious Queries

Claude Code can help you estimate and minimize query costs:

```
"How much would this query cost to run?"
"Rewrite this query to scan less data"
"Add partitioning to reduce query costs for date-filtered queries"
```

## 📁 Repository Structure

```
├── CLAUDE.md                 # Claude Code instructions
├── README.md                 # This file
├── modules/
│   ├── 01-fundamentals/      # Basic exploration and modeling
│   ├── 02-dimensional-modeling/  # Star schema patterns
│   └── 03-advanced-patterns/ # SCDs, partitioning, nested fields
└── examples/
    └── synthetic-data/       # E-commerce dataset generator
```

## 🎓 Learning Path

```
                    ┌─────────────────────┐
                    │   01 Fundamentals   │
                    │  (Public Datasets)  │
                    └──────────┬──────────┘
                               │
                    ┌──────────▼──────────┐
                    │ 02 Dimensional      │
                    │    Modeling         │
                    └──────────┬──────────┘
                               │
                    ┌──────────▼──────────┐
                    │ 03 Advanced         │
                    │    Patterns         │
                    └─────────────────────┘
```

## 📖 Additional Resources

- [BigQuery Documentation](https://cloud.google.com/bigquery/docs)
- [Kimball Dimensional Modeling](https://www.kimballgroup.com/data-warehouse-business-intelligence-resources/kimball-techniques/dimensional-modeling-techniques/)
- [Claude Code Documentation](https://docs.anthropic.com/claude-code)

## 🤝 Contributing

Found an issue or want to add an example? PRs welcome!

## 📄 License

MIT
