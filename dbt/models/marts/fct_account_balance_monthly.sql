-- Dense monthly balance: one row per Account per month, from the open month through the last data month.
-- Months without a Transaction carry the previous month-end balance forward.
-- Assumes every Account has a Transaction in its open month (true for Berka): the not_null test on
-- month_end_balance fails loudly if a leading month has nothing to carry.
-- The end month is fixed (ADR 0002), never derived from the wall clock.
with account_months as (
    select
        account_id,
        explode(
            sequence(
                trunc(opened_date, 'MM'),
                to_date('{{ var("last_data_month") }}'),
                interval 1 month
            )
        ) as month_start
    from {{ ref('stg_berka__account') }}
    -- sequence() errors when start > stop, e.g. a var override earlier than an account's open month
    where trunc(opened_date, 'MM') <= to_date('{{ var("last_data_month") }}')
),

joined as (
    select
        account_months.account_id,
        account_months.month_start,
        balance.month_end_balance
    from account_months
    left join {{ ref('int_account_month_end_balance') }} as balance
        on
            account_months.account_id = balance.account_id
            and account_months.month_start = balance.month_start
)

select
    account_id,
    month_start,
    last_value(month_end_balance, true) over (
        partition by account_id
        order by month_start
        rows between unbounded preceding and current row
    ) as month_end_balance,
    month_end_balance is null as is_carried_forward
from joined
