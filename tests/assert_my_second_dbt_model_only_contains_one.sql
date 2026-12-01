-- Singular data test: return violating warehouse rows; zero rows means pass.
-- Generic data tests (unique and not_null) are defined in models/example/schema.yml.
select id
from {{ ref('my_second_dbt_model') }}
where id is null or id <> 1
