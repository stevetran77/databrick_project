-- A12 (unemployment 1995) and A15 (crimes 1995) contain '?' for one district: try_cast gives NULL.
select
    cast(A1 as int) as district_id,
    A2 as district_name,
    A3 as region,
    cast(A4 as int) as inhabitants,
    cast(A10 as decimal(5, 2)) as urban_inhabitants_ratio,
    cast(A11 as int) as average_salary,
    try_cast(A12 as decimal(5, 2)) as unemployment_rate_1995,
    cast(A13 as decimal(5, 2)) as unemployment_rate_1996,
    cast(A14 as int) as entrepreneurs_per_1000,
    try_cast(A15 as int) as crimes_1995,
    cast(A16 as int) as crimes_1996
from {{ source('bronze', 'district') }}
