-- One row per Customer (a Client who Owns at least one Account); Disponent-only Clients are excluded.
-- Age is measured at the fixed as-of date (ADR 0002), never the wall clock.
with owned_accounts as (
    select
        client_id,
        account_id
    from {{ ref('stg_berka__disposition') }}
    where disposition_role = 'owner'
),

accounts as (
    select
        client_id,
        count(*) as account_count
    from owned_accounts
    group by client_id
),

cards as (
    select
        disposition.client_id,
        count(*) as card_count
    from {{ ref('stg_berka__card') }} as card
    inner join {{ ref('stg_berka__disposition') }} as disposition
        on card.disposition_id = disposition.disposition_id
    group by disposition.client_id
),

loans as (
    select
        client_id,
        count(*) as loan_count,
        coalesce(max(cast(is_bad_loan as int)), 0) = 1 as has_bad_loan
    from {{ ref('fct_loan') }}
    group by client_id
),

orders as (
    select
        owned_accounts.client_id,
        count(*) as permanent_order_count,
        sum(permanent_order.amount) as permanent_order_total_amount
    from {{ ref('stg_berka__permanent_order') }} as permanent_order
    inner join owned_accounts on permanent_order.account_id = owned_accounts.account_id
    group by owned_accounts.client_id
),

balances as (
    select
        owned_accounts.client_id,
        sum(balance.month_end_balance) as latest_balance
    from {{ ref('fct_account_balance_monthly') }} as balance
    inner join owned_accounts on balance.account_id = owned_accounts.account_id
    where balance.month_start = cast('{{ var("last_data_month") }}' as date)
    group by owned_accounts.client_id
)

select
    client.client_id,
    client.gender,
    floor(months_between(cast('{{ var("as_of_date") }}' as date), client.birth_date) / 12) as age,
    client.district_id,
    district.district_name,
    district.region,
    accounts.account_count,
    coalesce(cards.card_count, 0) as card_count,
    coalesce(loans.loan_count, 0) as loan_count,
    coalesce(loans.has_bad_loan, false) as has_bad_loan,
    coalesce(orders.permanent_order_count, 0) as permanent_order_count,
    coalesce(orders.permanent_order_total_amount, 0) as permanent_order_total_amount,
    balances.latest_balance
from {{ ref('stg_berka__client') }} as client
inner join accounts on client.client_id = accounts.client_id
left join {{ ref('stg_berka__district') }} as district on client.district_id = district.district_id
left join cards on client.client_id = cards.client_id
left join loans on client.client_id = loans.client_id
left join orders on client.client_id = orders.client_id
left join balances on client.client_id = balances.client_id
