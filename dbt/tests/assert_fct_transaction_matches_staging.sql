-- The incremental fact must hold exactly the staged Transactions: same row count and same total amount.
with staged as (
    select
        count(*) as n,
        sum(amount) as total_amount
    from {{ ref('stg_berka__transaction') }}
),

fact as (
    select
        count(*) as n,
        sum(amount) as total_amount
    from {{ ref('fct_transaction') }}
)

select
    staged.n as staged_rows,
    fact.n as fact_rows,
    staged.total_amount as staged_total,
    fact.total_amount as fact_total
from staged
cross join fact
where staged.n != fact.n or staged.total_amount is distinct from fact.total_amount
