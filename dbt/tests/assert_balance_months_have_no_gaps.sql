-- Every Account must have exactly one row per month from its open month to the last data month.
select
    account.account_id,
    count(balance.month_start) as actual_months,
    months_between(to_date('{{ var("last_data_month") }}'), trunc(account.opened_date, 'MM')) + 1 as expected_months
from {{ ref('stg_berka__account') }} as account
left join {{ ref('fct_account_balance_monthly') }} as balance on account.account_id = balance.account_id
group by account.account_id, account.opened_date
having count(balance.month_start) != months_between(to_date('{{ var("last_data_month") }}'), trunc(account.opened_date, 'MM')) + 1
