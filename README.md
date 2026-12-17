# dbt + DuckDB Analytics Portfolio

A local analytics warehouse that turns three raw, messy datasets into tested, documented,
dashboard-ready marts. No cloud warehouse, no credentials: clone it and run it in a few minutes.

## Problem

Raw data rarely arrives analysis-ready. This project covers three common cases:
- **E-commerce (Olist, 100k orders):** order, item, customer and product CSVs with order-scoped customer IDs that hide repeat buyers.
- **GitHub Archive (450k events):** nested JSON with a different payload shape per event type.
- **Personal finance:** an expense log with raw needs/wants tags (Indonesian labels) and no spending groups a budget can use.

The question is the same for all three: *what is happening, and can I trust the number?*

## Action

| | |
| --- | --- |
| **Stack** | dbt Core 1.10 · DuckDB · dbt-utils · GitHub Actions CI · Metabase (optional, Docker) |
| **Staging** (views) | Rename, cast and flatten raw sources, one model per source table |
| **Intermediate** (tables) | Reusable business logic, e.g. per-repo activity state |
| **Marts** (tables) | Facts, dimensions and summaries that BI tools consume |
| **Snapshot** | SCD Type 2 history of repository activity (check strategy) |
| **Tests** | `not_null`, `unique`, `relationships`, `accepted_values` + 7 custom SQL assertions |
| **Other dbt features** | Incremental models, custom materialization, macros, project vars, exposures |

Each domain is built in layers (staging → intermediate → marts), and every model and column is documented in `schema.yml`.

## Result

- **24 models, 100 data tests, 1 snapshot, 3 exposures**. `dbt build` passes from a fresh clone (PASS=133, ERROR=0).
- **E-commerce:** `fact_orders`, `dim_customers`, `monthly_revenue`, `cohort_analysis`,
  `customer_lifetime_value` (keyed on `customer_unique_id` so repeat buyers are counted correctly).
- **GitHub:** `github_activity_summary`, `repo_workflow_discipline` (push vs PR ratio),
  `repo_growth_signals`, `pr_review_patterns`, `hourly_push_activity`.
- **Personal finance:** `fact_monthly_spending`, `categories_spending_trend`, with a macro that maps raw tags into budget groups (e.g. Essential Food vs Discretionary Food).
- CI runs the same build on every push and PR to `main`.

## Artifact

Run it (Python 3.9+):

```bash
pip install -r requirements.txt
dbt deps
dbt build
```

`profiles.yml` lives in the repo and writes to a local `dev.duckdb` file. `dbt build` loads the CSV
seeds itself, and an `on-run-start` hook loads the raw GitHub JSON from `data/github_archive/`.

Browse lineage and docs: `dbt docs generate && dbt docs serve`

E-commerce lineage, from seed to dashboard exposure:

![Lineage graph](docs/lineage.png)

```text
models/
  staging/       ecommerce · github · personal_finance · sample
  intermediate/  github
  marts/         ecommerce · github · personal_finance
snapshots/       SCD2 repo activity
macros/          schema naming, spending classification, incremental filter, custom materialization
tests/           singular data assertions
```

Write-up on Medium: [I thought dbt was just SQL with version control. I was wrong.](https://medium.com/@adhamerlangga/i-thought-dbt-was-just-sql-with-version-control-i-was-wrong-a3c7c5daf698)

Data: [Olist Brazilian E-Commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) · [GH Archive](https://www.gharchive.org/) (2024-01-01, hours 0–2)
