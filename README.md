# dbt DuckDB Learning Project

A hands-on dbt project built around three real-world analytics domains. The full warehouse workflow runs locally using **dbt-duckdb** — no cloud data warehouse required.

The project covers dbt project structure, source definitions, schema tests, custom tests, macros, incremental models, snapshots, exposures, packages, and CI/CD conventions.

## Architecture

![Local Analytics Engineering Stack](docs/architecture.jpg)

The stack has four layers connected by an automation runtime:

| # | Layer | Tools |
| --- | --- | --- |
| 1 | **Development & Modeling** | Python, dbt Core, dbt-utils |
| 2 | **Transformation** | dbt Models, dbt Tests, dbt Docs, Macros |
| 3 | **Storage & Compute** | DuckDB (Raw → Staging → Intermediate → Marts → Snapshots) |
| 4 | **BI / Analytics** | Metabase — Dashboards & Exploration |

**Automation & Runtime** (bottom layer):
- **GitHub Actions CI** — runs `dbt deps`, builds and tests models, generates docs
- **Docker Compose** — runs Metabase locally, orchestrates the BI runtime

## Quick Start

**Prerequisites:** Python 3.8+, pip

1. Install the adapter and packages:

```bash
pip install dbt-duckdb
dbt deps
```

2. Verify the connection:

```bash
dbt debug
```

3. Load seed data:

```bash
dbt seed
```

4. Run models and tests:

```bash
dbt run
dbt test
```

5. Browse the docs:

```bash
dbt docs generate
dbt docs serve
```

Open `http://localhost:8080` to explore the lineage graph, model descriptions, and test results.

## Project Layout

```text
models/
  staging/          ← views; close to source tables, clean names and cast types
  intermediate/     ← tables; reusable business logic, not exposed to BI tools
  marts/            ← tables; business-facing facts, dimensions, and summaries
macros/             ← reusable SQL/Jinja logic
snapshots/          ← slowly changing dimension tracking
seeds/              ← raw CSV files loaded into DuckDB
tests/              ← custom singular test assertions
```

Model dependencies are declared in SQL through `ref()` and `source()`. dbt infers the DAG from those references and determines execution order automatically.

Tests and documentation live beside the models in schema YAML files — they are part of the project's quality contract, not optional metadata.

## Datasets & Domains

### E-commerce Analytics (Olist)

Dataset: [Olist Brazilian E-Commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) — public dataset of orders, customers, and products.

CSV files are already in `seeds/ecommerce_brazillian_olist/`. Load and run:

```bash
dbt seed --select ecommerce_brazillian_olist
dbt run --select staging.ecommerce+
dbt test --select staging.ecommerce+
```

| Layer | Models |
| --- | --- |
| Staging | `stg_customers`, `stg_orders`, `stg_order_items`, `stg_products` |
| Marts | `dim_customers`, `dim_products`, `fact_orders` |
| Analytics | `monthly_revenue`, `product_performance`, `customer_lifetime_value`, `cohort_analysis` |

Note: customer-level analysis uses `customer_unique_id`, not `customer_id`. Olist's `customer_id` is order-scoped; `customer_unique_id` is the stable identity across orders.

### Personal Finance Tracker

Dataset: sample personal finance CSV in `seeds/personal_finance/`.

```bash
dbt seed --select personal_finance
dbt run --select staging.personal_finance+
dbt test --select staging.personal_finance+
```

| Layer | Models |
| --- | --- |
| Staging | `stg_expenses` |
| Marts | `fact_monthly_spending`, `categories_spending_trend` |

The `classify_spending` macro in `macros/classify_spending.sql` handles category assignment logic. `stg_expenses` uses the `incremental_timestamp_filter` macro for incremental materialization.

### GitHub Archive Analysis

Dataset: GitHub Archive event data. Raw JSON/Parquet files must be placed in `data/github_archive/` before running — they are not included in the repo due to size.

```bash
dbt run --select staging.github+
dbt test --select staging.github+
```

| Layer | Models |
| --- | --- |
| Staging | `stg_github_events` |
| Intermediate | `int_github_repo_activity_state` |
| Marts | `dim_repos`, `dim_actors`, `hourly_push_activity`, `repo_workflow_discipline`, `repo_growth_signals`, `pr_review_patterns`, `github_activity_summary` |
| Snapshots | `github_repo_activity_state_snapshot` |

Analysis thresholds are controlled by variables in `dbt_project.yml`:

```bash
dbt run --vars '{"github_pr_heavy_ratio_threshold": 2.0}'
```

Run the snapshot separately:

```bash
dbt snapshot --select github_repo_activity_state_snapshot
```

## Useful Commands

Install dependencies:

```bash
pip install dbt-duckdb
dbt deps
```

Check the dbt connection:

```bash
dbt debug
```

Load seed data:

```bash
dbt seed
```

Run the full project:

```bash
dbt run
dbt test
```

Run selected areas:

```bash
dbt run --select staging.*
dbt run --select marts.*
dbt run --select +fact_orders        # fact_orders and all its upstream models
dbt test --select stg_expenses
dbt test --select source:*           # test all source freshness and schema tests
```

Run snapshots:

```bash
dbt snapshot
```

Generate and serve documentation:

```bash
dbt docs generate
dbt docs serve
```

Compile without executing:

```bash
dbt compile --select <model_name>
```

## Configuration

`dbt_project.yml` sets materializations and schemas:

- Staging models → views in the `staging` schema
- Intermediate models → tables in the `intermediate` schema
- Mart models → tables in the `marts` schema
- E-commerce seeds → `raw_ecommerce` schema
- Personal finance seeds → `raw_personal_finance` schema

The project overrides dbt's default schema naming via `macros/generate_schema_name.sql`. This keeps schema names clean (e.g. `staging` instead of `<your_profile>_staging`) regardless of the target profile.

GitHub analysis variables in `dbt_project.yml`:

```yaml
vars:
  github_pr_heavy_ratio_threshold: 1.5
  github_balanced_ratio_threshold: 3
  github_growth_event_types: [WatchEvent, ForkEvent]
```

## References

- dbt documentation: https://docs.getdbt.com/
- dbt DuckDB adapter: https://github.com/duckdb/dbt-duckdb
- DuckDB: https://duckdb.org/
- dbt-utils package: https://hub.getdbt.com/dbt-labs/dbt_utils/latest/
- Olist Brazilian E-Commerce dataset: https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce
- GitHub Archive: https://www.gharchive.org/
