-- Source dates are YYMMDD in 1993-1998; 'yy' would resolve to 20YY, so the century is prefixed explicitly.
select
    cast(account_id as bigint) as account_id,
    cast(district_id as int) as district_id,
    to_date(concat('19', `date`), 'yyyyMMdd') as opened_date,
    frequency as statement_frequency_raw,
    case frequency
        when 'POPLATEK MESICNE' then 'monthly'
        when 'POPLATEK TYDNE' then 'weekly'
        when 'POPLATEK PO OBRATU' then 'after_transaction'
    end as statement_frequency
from {{ source('bronze', 'account') }}
