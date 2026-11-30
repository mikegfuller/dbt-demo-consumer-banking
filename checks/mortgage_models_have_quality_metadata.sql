-- Project governance runs locally before warehouse work.
-- Ephemeral join logic is unit-tested; materialized models need data tests.
with mortgage_models as (
    select unique_id, name, description, materialized
    from {{ info_schema('models') }}
    where enabled
        and package_name = (
            select project_name from {{ info_schema('project') }}
        )
        and original_file_path like 'models/mortgage_servicing/%'
)

select unique_id, name, 'missing_description' as violation
from mortgage_models
where trim(coalesce(description, '')) = ''

union all

select m.unique_id, m.name, 'missing_data_tests' as violation
from mortgage_models as m
where m.materialized <> 'ephemeral'
    and not exists (
        select 1
        from {{ info_schema('data_tests') }} as t
        where t.enabled and t.node_unique_id = m.unique_id
    )
