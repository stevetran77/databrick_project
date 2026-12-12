-- fct_loan inner-joins to the Owner and client; a loan lost in those joins would shrink the Default Rate denominator.
select s.loan_id
from {{ ref('stg_berka__loan') }} as s
left join {{ ref('fct_loan') }} as f on s.loan_id = f.loan_id
where f.loan_id is null
