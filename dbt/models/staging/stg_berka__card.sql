-- `issued` is 'YYMMDD HH:MM:SS' in 1993-1998; the century is prefixed explicitly (as in the other staging models).
-- Card types are already English in the source; the _raw column keeps the source value as-is.
select
    cast(card_id as bigint) as card_id,
    cast(disp_id as bigint) as disposition_id,
    type as card_type_raw,
    case type
        when 'junior' then 'junior'
        when 'classic' then 'classic'
        when 'gold' then 'gold'
    end as card_type,
    to_date(concat('19', substring(issued, 1, 6)), 'yyyyMMdd') as issued_date
from {{ source('bronze', 'card') }}
