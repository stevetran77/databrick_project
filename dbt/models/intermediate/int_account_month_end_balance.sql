-- A view, not ephemeral: dbt cannot unit test ephemeral models.
{{ config(materialized='view') }}

-- One row per Account per month that has at least one Transaction.
-- Month-end balance = the reported balance after the LAST Transaction of the month's last active day.
-- trans_id is not chronological within a day, so the last Transaction is found by walking the balance
-- chain: it is the one whose balance_after is not the balance_before of any OTHER Transaction that day
-- (comparing against itself would wrongly rule out zero-amount Transactions).
-- Ties (rare, ~1% of days) fall back to the highest transaction_id so every run gives the same answer.
-- The source balance column is trusted over a running sum: it drifts slightly from summed amounts.
with txn as (
    select
        account_id,
        transaction_id,
        transaction_date,
        trunc(transaction_date, 'MM') as month_start,
        balance_after,
        cast(
            balance_after - case when transaction_type = 'credit' then amount else -amount end
            as decimal(18, 2)
        ) as balance_before
    from {{ ref('stg_berka__transaction') }}
),

with_last_day as (
    select
        *,
        max(transaction_date) over (partition by account_id, month_start) as last_active_day
    from txn
),

last_day_only as (
    select * from with_last_day
    where transaction_date = last_active_day
),

flagged as (
    select
        txn.*,
        count(later.transaction_id) = 0 as is_chain_end
    from last_day_only as txn
    left join last_day_only as later
        on
            txn.account_id = later.account_id
            and txn.transaction_date = later.transaction_date
            and txn.transaction_id != later.transaction_id
            and txn.balance_after = later.balance_before
    group by all
),

ranked as (
    select
        *,
        row_number() over (
            partition by account_id, month_start
            order by is_chain_end desc, transaction_id desc
        ) as rn
    from flagged
)

select
    account_id,
    month_start,
    balance_after as month_end_balance
from ranked
where rn = 1
