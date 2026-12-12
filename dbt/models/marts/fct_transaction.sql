{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='transaction_id',
        on_schema_change='append_new_columns'
    )
}}

-- One row per Transaction. Incremental by transaction_date, merged on transaction_id.
-- trans_id is not chronological, so the date is the watermark. The lookback re-reads the last few
-- days on every run: rows that were already loaded just merge onto themselves, late rows get in.
-- Limit: a row dated more than the lookback before the newest loaded date is missed by incremental runs.
-- assert_fct_transaction_matches_staging fails when that happens; fix it with `dbt run --full-refresh`.
-- coalesce: an empty table (interrupted first run) has no max date and must still load everything.
select
    transaction_id,
    account_id,
    transaction_date,
    transaction_type,
    operation_type,
    payment_purpose,
    amount,
    case transaction_type when 'credit' then amount when 'debit' then -amount end as signed_amount,
    balance_after,
    partner_bank,
    partner_account
from {{ ref('stg_berka__transaction') }}
{% if is_incremental() %}
    where transaction_date >= (
        select coalesce(date_sub(max(loaded.transaction_date), {{ var('transaction_lookback_days') }}), cast('1900-01-01' as date))
        from {{ this }} as loaded
    )
{% endif %}
