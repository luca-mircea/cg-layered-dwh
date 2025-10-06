{{ config(
    tags=['interview'],
    materialized='incremental',
    incremental_strategy='merge',
    unique_key=['customer_short_code', 'dc_site_code', 'asset_id', 'event_dth'],
    cluster_by=['customer_short_code', 'dc_site_code']
    ) }}

{% set execution_interval_start = var(
    "execution_interval_start",
    (modules.datetime.datetime.now() - modules.datetime.timedelta(hours=25))
) %}
{% set execution_interval_end = var(
    "execution_interval_end",
    (modules.datetime.datetime.now() - modules.datetime.timedelta(hours=24))
) %}

-- note: these intervals make our pipeline idempotent, i.e.
-- we can run it for any time at any time
{% set execution_interval_start_str = execution_interval_start.strftime("%Y-%m-%d %H:%M:%S") %}
{% set execution_interval_end_str = execution_interval_end.strftime("%Y-%m-%d %H:%M:%S") %}

-- note: this code is pretty much identical with
-- that in interview_ev_dcasset_crah_base, so I should
-- use a macro. however, to reduce time consumption
-- I prefer copy/pasting

WITH chlr_assets AS (
    SELECT
        customer_short_code,
        dc_site_code,
        asset_id
    FROM {{ ref('interview_bc_dcasset_chlr') }}
),
aggregation_step AS (
    SELECT
        imeo.customer_short_code,
        imeo.dc_site_code,
        imeo.asset_id,
        date_trunc('hour', imeo.event_dts)  AS event_dth,
        imeo.datapoint,
        imeo.metric_value
    FROM {{ ref('interview_model_ehs_out') }} AS imeo
    INNER JOIN chlr_assets
    ON imeo.customer_short_code = chlr_assets.customer_short_code
    AND imeo.dc_site_code = chlr_assets.dc_site_code
    AND imeo.asset_id = chlr_assets.asset_id
    WHERE imeo.event_dts >= {{ execution_interval_start }}
    AND imeo.event_dts < {{ execution_interval_end }}
)

SELECT *
FROM aggregation_step
PIVOT (
    AVG(metric_value) AS metric_avg,
    STDDEV(metric_value) AS metric_stddev
    FOR datapoint IN ('TEMPERATURE', 'HUMIDITY')  -- add more datapoints as needed
) AS p
ORDER BY customer_short_code, dc_site_code, asset_id, event_dth
