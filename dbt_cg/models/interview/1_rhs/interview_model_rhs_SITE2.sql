{{ config(
    tags=['interview'],
    materialized='incremental',
    incremental_strategy='merge',
    unique_key=['customer_short_code', 'dc_site_code', 'asset_id'],
    cluster_by=['customer_short_code', 'dc_site_code']
    ) }}

-- for explanations please see notes in
-- dbt_cg/models/interview/1_rhs/interview_model_rhs_SITE1.sql

-- create excution_date that can be passed, but defaults to yesterday
{% set execution_date = var("execution_date", "'" ~ (modules.datetime.date.today() - modules.datetime.timedelta(days=1)) ~ "'") %}
{% set interval_counter = var("interval_counter", 2) %}
{% set interval_type = var("interval_type", "DAY") %}

with src as (
  select
    tenant_code,
    site_code,
    device_id,
    try_cast(ts as timestamp) as ts,
    datapoint,
    try_cast(value as float) as value  -- this is a bit of an antipattern, we shouldn't use key words as aliases
  from {{ ref('generate_lnd_interview_data_SITE2') }}
  -- you can call me boomer, but I prefer capital leters for SQL keywords
  WHERE try_cast(ts AS TIMESTAMP) > {{ execution_date }} - INTERVAL {{ interval_counter }} {{ interval_type }}
  AND try_cast(ts AS TIMESTAMP) < {{ execution_date }}
)
select * from src


