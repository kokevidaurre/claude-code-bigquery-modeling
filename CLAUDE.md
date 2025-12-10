# Claude Code BigQuery Modeling

Educational repository demonstrating data modeling patterns in BigQuery using Claude Code.

## Project Purpose

Teach progressive BigQuery data modeling skills through hands-on examples:
- **Module 1**: Fundamentals using public datasets
- **Module 2**: Dimensional modeling (star schemas, facts/dimensions)
- **Module 3**: Advanced patterns (SCDs, partitioning, nested/repeated fields)

## Working with This Repo

### Prerequisites
- Google Cloud project with BigQuery enabled
- `bq` CLI authenticated (`gcloud auth application-default login`)
- Claude Code CLI

### Public Datasets Used
- `bigquery-public-data.chicago_taxi_trips`
- `bigquery-public-data.stackoverflow`
- `bigquery-public-data.github_repos`

### Synthetic Dataset
The `examples/synthetic-data/` folder contains scripts to generate a realistic e-commerce dataset for practicing specific modeling patterns.

## Claude Code Usage Patterns

When working on modeling tasks:

1. **Schema exploration**: Use `bq show` and `bq query` to understand existing structures
2. **Model design**: Create DDL statements with appropriate partitioning/clustering
3. **Data quality**: Validate with COUNT, NULL checks, and referential integrity queries
4. **Documentation**: Generate schema documentation from metadata

## Code Conventions

- SQL files use `.sql` extension
- Use UPPER CASE for SQL keywords
- Include cost estimates in comments for large queries
- Partition tables by date when >1GB expected
- Cluster by frequently filtered columns

## Teaching Approach

Each module follows:
1. **Concept** - What and why
2. **Explore** - Investigate with Claude Code
3. **Design** - Model the solution
4. **Implement** - Create the objects
5. **Validate** - Verify correctness
