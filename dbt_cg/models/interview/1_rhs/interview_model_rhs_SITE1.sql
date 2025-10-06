{{ config(
    tags=['interview'],
    materialized='incremental',
    incremental_strategy='merge',
    unique_key=['customer_short_code', 'dc_site_code', 'asset_id'],
    cluster_by=['customer_short_code', 'dc_site_code']
    ) }}

/*
Notes:
- insert_overwrite might make more sense if we want to process this by partitions
    rather than row-by-row. Partitions would be defined by customer X dc_id X date_collected
- the requirements ask for a composite unique key at the event level, but the
    implementation is at the device level. I opted for the device level since
    reprocessing the data for an entire device makes more sense (imo) than going
    event-by-event, and this is because the data is late or corrupted, it is risky
    to process it at anything other than the device level, because if the events
    change, then we will have the old (incorrect) events as well as the new ones.
    Replacing the entire data by partition might be less efficient computationally,
    but safer in terms of data contents. In this situation we would opt for the
    insert_overwrite incremental strategy, which is optimized for this use case,
    as opposed to the merge strategy which is optimized for updating individual rows
    (which makes more sense when their ids are more guaranteed to be fixed/stable)
- the intervals to process can be passed as part of the execution; normally batches are
    1 day or 1 week, so using the "INTERVAL" to extend the window is uncommon, but it is
    possible to do. I have set all variables to have defaults, but these can be overwritten
    by running """dbt run -s path/to/model.sql --vars "{'execution_date': '2025-09-15', 'interval_counter': 3, 'interval_type': 'WEEK'}" """
*/

-- create excution_date that can be passed, but defaults to yesterday
{% set execution_date = var("execution_date", "'" ~ (modules.datetime.date.today() - modules.datetime.timedelta(days=1)) ~ "'") %}
{% set interval_counter = var("interval_counter", 2) %}
{% set interval_type = var("interval_type", "DAY") %}

with src as (
  select
    customer_short_code,
    dc_site_code,
    asset_id,
    try_cast(event_dts as timestamp) as event_dts,
    datapoint,
    try_cast(metric_value as float) as metric_value
  from {{ ref('generate_lnd_interview_data_SITE2') }}
  WHERE try_cast(ts AS TIMESTAMP) > {{ execution_date }} - INTERVAL {{ interval_counter }} {{ interval_type }}
  AND try_cast(ts AS TIMESTAMP) < {{ execution_date }}
)
select * from src
