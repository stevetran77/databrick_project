{#
  birth_number is YYMMDD; women have 50 added to the month (MM > 50).
  Years are all 19YY (Berka clients are born 1900s).
#}
with parsed as (
    select
        client_id,
        district_id,
        birth_number,
        cast(substring(birth_number, 1, 2) as int) as yy,
        cast(substring(birth_number, 3, 2) as int) as mm_raw,
        cast(substring(birth_number, 5, 2) as int) as dd
    from {{ source('bronze', 'client') }}
)

select
    cast(client_id as bigint) as client_id,
    cast(district_id as int) as district_id,
    birth_number as birth_number_raw,
    case when mm_raw > 50 then 'female' else 'male' end as gender,
    -- try_cast: a malformed birth_number gives NULL (caught by the not_null test), not a build failure
    try_cast(
        concat_ws(
            '-',
            cast(1900 + yy as string),
            lpad(cast(case when mm_raw > 50 then mm_raw - 50 else mm_raw end as string), 2, '0'),
            lpad(cast(dd as string), 2, '0')
        ) as date
    ) as birth_date
from parsed
