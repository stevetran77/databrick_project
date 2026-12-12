-- A Transaction dated before its Account's open month would fall outside the month spine and vanish.
select
    balance.account_id,
    balance.month_start
from {{ ref('int_account_month_end_balance') }} as balance
left join {{ ref('fct_account_balance_monthly') }} as mart
    on balance.account_id = mart.account_id and balance.month_start = mart.month_start
where mart.account_id is null
