-- Source dates are YYMMDD in 1993-1998; 'yy' would resolve to 20YY, so the century is prefixed explicitly.
select
    cast(loan_id as bigint) as loan_id,
    cast(account_id as bigint) as account_id,
    to_date(concat('19', `date`), 'yyyyMMdd') as loan_date,
    cast(amount as decimal(18, 2)) as amount,
    cast(duration as int) as duration_months,
    cast(payments as decimal(18, 2)) as monthly_payment,
    status as loan_status_raw,
    case status
        when 'A' then 'finished_paid'
        when 'B' then 'finished_unpaid'
        when 'C' then 'running_ok'
        when 'D' then 'running_in_debt'
    end as loan_status
from {{ source('bronze', 'loan') }}
