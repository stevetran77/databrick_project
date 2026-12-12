-- One row per Loan, enriched with its owning Customer (Owner disposition only).
-- Age is measured at the loan date, never current_date() (ADR 0002).
with owner as (
    select
        account_id,
        client_id
    from {{ ref('stg_berka__disposition') }}
    where disposition_role = 'owner'
)

select
    loan.loan_id,
    loan.account_id,
    owner.client_id,
    loan.loan_date,
    loan.amount,
    loan.duration_months,
    loan.monthly_payment,
    loan.loan_status_raw,
    loan.loan_status,
    loan.loan_status_raw in ('B', 'D') as is_bad_loan,
    loan.loan_status_raw in ('A', 'C') as is_good_loan,
    loan.loan_status_raw in ('A', 'B') as is_finished_loan,
    floor(months_between(loan.loan_date, client.birth_date) / 12) as client_age_at_loan,
    client.gender as client_gender,
    district.district_name as account_district_name,
    district.region as account_region
from {{ ref('stg_berka__loan') }} as loan
inner join {{ ref('stg_berka__account') }} as account on loan.account_id = account.account_id
inner join owner on loan.account_id = owner.account_id
inner join {{ ref('stg_berka__client') }} as client on owner.client_id = client.client_id
left join {{ ref('stg_berka__district') }} as district on account.district_id = district.district_id
