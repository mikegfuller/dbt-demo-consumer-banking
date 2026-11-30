# dbt test examples

This project includes runnable examples of five complementary validation types for dbt v2 Stable on Snowflake.

| Type | Example | What it validates | When it runs |
| --- | --- | --- | --- |
| Data test | `models/example/schema.yml`: existing `unique` / `not_null`; `tests/assert_my_second_dbt_model_only_contains_one.sql`: singular SQL test | Actual warehouse rows satisfy assertions. Singular tests return failing rows; zero rows passes. | `dbt test` or `dbt build` |
| Unit test | `models/example/schema.yml`: `test_my_second_dbt_model_filters_ids` | With mocked parent rows containing 1, 2, 0, and null, the filter returns only 1. | `dbt test` or `dbt build` |
| Source freshness | `models/mortgage_servicing/_mortgage_servicing.yml`: payments and serviced-loans sources | Warn after 12 hours; error after 24 hours since the latest `_fivetran_synced` timestamp. | Separate `dbt freshness` command |
| Model contract | `models/example/schema.yml`: `my_second_dbt_model` | The model has exactly the declared `id` column with its numeric type. | Model build, before materialization |
| Check | `checks/example_models_have_descriptions.sql` | Both starter models have descriptions in project metadata. | `dbt check`, and automatically before `dbt build` |

## Mortgage-servicing validation

The same five validation types are applied to the real mortgage pipeline:

| Type | Mortgage implementation |
| --- | --- |
| Data tests | Existing primary-key/null checks and full-row source reconciliation; new mart relationships to staged payments/loans, non-null synchronization timestamps, and `tests/assert_mortgage_payment_dates_are_parseable.sql`. Orphan source payments remain allowed because the documented inner join intentionally excludes them. |
| Unit tests | `models/mortgage_servicing/_mortgage_unit_tests.yml` tests the intermediate join: multiple payments per loan, unmatched/null keys, no matches, retention of statuses and soft-deleted rows, and loan-side Fivetran metadata. These fixtures lock in current behavior; they do not recommend retaining soft-deleted rows for every use case. |
| Source freshness | Both raw sources use the verified `_fivetran_synced` timestamp. Warn after 12 hours and error after 24 hours; these remain provisional thresholds pending an agreed ingestion SLA. |
| Model contract | `mart_mortgage_loan_payments` declares all 15 existing columns and verified Snowflake types in `_mortgage_layers.yml`. Source numeric amounts remain `number(38, 0)` and dates remain text; no types or output columns are changed. |
| Checks | `checks/mortgage_models_have_quality_metadata.sql` requires descriptions for mortgage models and data tests for materialized mortgage models. It returns `unique_id` so resource selections are respected. |

```sh
# Build the mortgage dependency slice, including unit/data tests and the contract.
dbt build --select +int_mortgage_servicing__loan_payments+ --defer

# Run the mortgage metadata check without warehouse access.
dbt check mortgage_models_have_quality_metadata

# Run freshness separately for both raw sources.
dbt freshness --select source:bankdemo_mortgage_servicing.payments source:bankdemopg_mortgage_servicing.serviced_loans

# Compare the contracted mart and its downstream output against deployment.
dbt compare --select mart_mortgage_loan_payments+ --defer
```

Freshness based on `_fivetran_synced` measures the most recent row synchronization, not event recency or connector health when no rows change. Stale demo data is reported honestly; thresholds are not widened to make validation pass.

## Run the examples

Build both starter models, run the unit/data tests, and enforce the contract and metadata check:

```sh
dbt build --select +my_second_dbt_model+ --defer
```

Run individual validation types:

```sh
# Warehouse data tests only.
dbt test --select my_second_dbt_model,test_type:data

# Mocked-input unit test only; build the parent first using the build above.
dbt test --select test_my_second_dbt_model_filters_ids

# Metadata check only; runs locally without a warehouse connection.
dbt check example_models_have_descriptions

# Source freshness is separate from dbt build.
dbt freshness --select source:bankdemo_mortgage_servicing.payments
```

## Important distinctions

- **Data tests** validate stored data; **unit tests** validate model logic with static fixtures.
- **Contracts** validate the column names and types; they do not replace row-level tests such as `unique` and `not_null`.
- **Checks** validate project metadata using DuckDB SQL. The starter description check covers the example models; the mortgage quality check covers the mortgage directory. Both return `unique_id` to respect resource selection.
- **Source freshness** uses the verified `_fivetran_synced` ingestion timestamp on both mortgage sources. It measures row synchronization recency, not payment-date recency or connector health when no rows change.
- The 12/24-hour thresholds are illustrative, not an agreed production SLA. A static demo source may correctly report stale; tune these thresholds to the real load schedule.
- All warehouse commands run against the environment selected in dbt. Building these examples from Studio uses your development workspace; the freshness command reads the configured raw source table.

## References

- [Data tests](https://docs.getdbt.com/docs/build/data-tests)
- [Unit tests](https://docs.getdbt.com/docs/build/unit-tests)
- [Freshness configuration](https://docs.getdbt.com/reference/resource-configs/freshness)
- [Model contracts](https://docs.getdbt.com/reference/resource-configs/contract)
- [Checks](https://docs.getdbt.com/docs/build/checks)
