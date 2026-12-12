-- Every Owner Client must appear in client_360, and nobody else.
with owners as (
    select distinct client_id
    from {{ ref('stg_berka__disposition') }}
    where disposition_role = 'owner'
)
select coalesce(owners.client_id, mart.client_id) as client_id
from owners
full outer join {{ ref('client_360') }} as mart on owners.client_id = mart.client_id
where owners.client_id is null or mart.client_id is null
