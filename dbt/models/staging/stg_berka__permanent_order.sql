-- Blank k_symbol means "not given": the translated column is NULL, the _raw column keeps the source value.
select
    cast(order_id as bigint) as order_id,
    cast(account_id as bigint) as account_id,
    bank_to as partner_bank,
    account_to as partner_account,
    cast(amount as decimal(18, 2)) as amount,
    k_symbol as k_symbol_raw,
    case trim(k_symbol)
        when 'POJISTNE' then 'insurance_payment'
        when 'SIPO' then 'household_payment'
        when 'LEASING' then 'leasing'
        when 'UVER' then 'loan_payment'
    end as payment_purpose
from {{ source('bronze', 'order') }}
