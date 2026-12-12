-- Source dates are YYMMDD in 1993-1998; 'yy' would resolve to 20YY, so the century is prefixed explicitly.
-- Blank codes ('' or ' ') mean "not given": the translated column is NULL, the _raw column keeps the source value.
select
    cast(trans_id as bigint) as transaction_id,
    cast(account_id as bigint) as account_id,
    to_date(concat('19', `date`), 'yyyyMMdd') as transaction_date,
    cast(amount as decimal(18, 2)) as amount,
    cast(balance as decimal(18, 2)) as balance_after,
    type as transaction_type_raw,
    case type
        when 'PRIJEM' then 'credit'
        when 'VYDAJ' then 'debit'
        when 'VYBER' then 'debit'
    end as transaction_type,
    operation as operation_raw,
    case operation
        when 'VKLAD' then 'cash_deposit'
        when 'PREVOD Z UCTU' then 'incoming_transfer'
        when 'VYBER' then 'cash_withdrawal'
        when 'VYBER KARTOU' then 'card_withdrawal'
        when 'PREVOD NA UCET' then 'outgoing_transfer'
    end as operation_type,
    k_symbol as k_symbol_raw,
    case trim(k_symbol)
        when 'POJISTNE' then 'insurance_payment'
        when 'SLUZBY' then 'statement_fee'
        when 'UROK' then 'interest_credit'
        when 'SANKC. UROK' then 'penalty_interest'
        when 'SIPO' then 'household_payment'
        when 'DUCHOD' then 'pension_credit'
        when 'UVER' then 'loan_payment'
    end as payment_purpose,
    nullif(trim(bank), '') as partner_bank,
    nullif(trim(account), '') as partner_account
from {{ source('bronze', 'trans') }}
