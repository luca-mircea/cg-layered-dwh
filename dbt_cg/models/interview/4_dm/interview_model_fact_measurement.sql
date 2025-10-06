{{ config(tags=['interview']) }}


-- note: unclear whether/how to aggregate the data to the day level
-- so I won't be doing it. If I had to, I'd aggreggate before
-- unioning, although it doesn't make a huge difference

/*
This model is definitely to be made incrementally, since
it is large (therefore computationally expensive to compute
all the time) and we only really need to process the latest
slice of data, i.e. since yesterday. This leads to much faster
run times and cheaper cloud costs, but we must ensure to also
run full-refresh loads occasionally to prevent data drift.

*/


SELECT
    customer_short_code,
    dc_site_code,
    asset_id,
    event_dth,
    SPLIT_PART(metric, '_', 1) AS datapoint,    -- e.g. TEMPERATURE / HUMIDITY
    SPLIT_PART(metric, '_', 2) AS measure_type, -- e.g. AVG / STDDEV
    value AS metric_value
FROM {{ ref('interview_ev_dcasset_chlr_base') }}
UNPIVOT (
    value FOR metric IN (
        TEMPERATURE_AVG,
        TEMPERATURE_STDDEV,
        HUMIDITY_AVG,
        HUMIDITY_STDDEV
    )
) AS unpvt

UNION ALL

SELECT
    customer_short_code,
    dc_site_code,
    asset_id,
    event_dth,
    SPLIT_PART(metric, '_', 1) AS datapoint,    -- e.g. TEMPERATURE / HUMIDITY
    SPLIT_PART(metric, '_', 2) AS measure_type, -- e.g. AVG / STDDEV
    value AS metric_value
FROM {{ ref('interview_ev_dcasset_crah_base') }}
UNPIVOT (
    value FOR metric IN (
        TEMPERATURE_AVG,
        TEMPERATURE_STDDEV,
        HUMIDITY_AVG,
        HUMIDITY_STDDEV
    )
) AS unpvt
