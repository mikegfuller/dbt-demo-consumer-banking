-- Checks query project metadata locally with DuckDB, without warehouse reads.
-- Return unique_id so dbt can scope violations to the selected resources.
select unique_id
from {{ info_schema('models') }}
where enabled
    and package_name = (
        select project_name from {{ info_schema('project') }}
    )
    and name in ('my_first_dbt_model', 'my_second_dbt_model')
    and trim(coalesce(description, '')) = ''
