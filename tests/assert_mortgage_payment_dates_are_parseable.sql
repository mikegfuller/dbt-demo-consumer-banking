-- The downstream payment_day semantic dimension uses to_date(payment_date).
-- Surface invalid or missing dates as failing rows before metrics are queried.
select payment_id, payment_date
from {{ ref('mart_mortgage_loan_payments') }}
where payment_date is null
    or try_to_date(payment_date) is null
