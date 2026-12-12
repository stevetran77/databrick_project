select
    cast(disp_id as bigint) as disposition_id,
    cast(client_id as bigint) as client_id,
    cast(account_id as bigint) as account_id,
    type as disposition_role_raw,
    case type
        when 'OWNER' then 'owner'
        when 'DISPONENT' then 'disponent'
    end as disposition_role
from {{ source('bronze', 'disposition') }}
