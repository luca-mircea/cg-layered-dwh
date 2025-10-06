{{ config(tags=['interview']) }}

-- TODO: Map RHS SITE 1 to the standard EHS_IN schema.
-- Output columns (explicit only):
--   customer_short_code, dc_site_code, asset_id, event_dts (TIMESTAMP), datapoint, metric_value (FLOAT)
-- Guidance:
-- 1) Select only the required columns from {{ ref('interview_model_rhs_SITE1') }} (no SELECT *).
-- 2) Impute / calculate the missing minute level data points from rhs (there are holes in the data) and rationalize your missing value calucation approach
-- 3) Standardize datapoint names by joining the seed {{ ref('interview_datapoint_map') }} on
--    (customer_short_code, dc_site_code, source_datapoint) and output the "standard_datapoint" as "datapoint".
-- 4) Ensure safe typing with TRY_CAST for timestamps and numeric values where appropriate.
-- 5) Add/verify schema tests in interview_model_ehs_in.yml (not_null + unique grain).

SELECT
    rhss1.customer_short_code,
    rhss1.dc_site_code,
    rhss1.asset_id,
    -- no need to convert again since we did it in the previous layer
    COALESCE(rhss1.event_dts,
        MAX(rhss1.event_dts) OVER (
            PARTITION BY
            rhss1.customer_short_code, rhss1.dc_site_code, rhss1.asset_id)) AS event_dts,
    idm.standard_datapoint                                                  AS datapoint,
    rhss1.metric_value -- converted in the previous layer
FROM {{ ref('interview_model_rhs_SITE1') }} AS rhss1
LEFT JOIN {{ ref('interview_datapoint_map') }} AS idm
ON idm.customer_short_code = rhss1.customer_short_code
AND idm.dc_site_code = rhss1.dc_site_code
AND idm.source_datapoint = rhss1.datapoint


/*
Note: for the missing measurement values I would interpolate them
across time linearly or logarithmically, depending on the physical
processes involved and/or patterns seen in the parts of data where
we have more numbers.

Example code from ChatGPT for this:

WITH data AS (
    SELECT
        customer_short_code,
        dc_site_code,
        asset_id,
        event_dts,
        metric_value
    FROM your_table
),

-- Step 1: Find the previous known value
neighbors AS (
    SELECT
        customer_short_code,
        dc_site_code,
        asset_id,
        event_dts,
        metric_value
        LAST_VALUE(metric_value IGNORE NULLS) OVER (
            PARTITION BY customer_short_code, dc_site_code, asset_id
            ORDER BY event_dts
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS prev_value,
        LAST_VALUE(event_dts IGNORE NULLS) OVER (
            PARTITION BY customer_short_code, dc_site_code, asset_id
            ORDER BY event_dts
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS prev_time,
        FIRST_VALUE(metric_value IGNORE NULLS) OVER (
            PARTITION BY customer_short_code, dc_site_code, asset_id
            ORDER BY event_dts
            ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING
        ) AS next_value,
        FIRST_VALUE(event_dts IGNORE NULLS) OVER (
            PARTITION BY customer_short_code, dc_site_code, asset_id
            ORDER BY event_dts
            ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING
        ) AS next_time
    FROM data
)

-- Step 2: Apply interpolation
SELECT
    event_dts,
    CASE
        WHEN metric_value IS NOT NULL THEN metric_value
        WHEN prev_value IS NOT NULL AND next_value IS NOT NULL THEN
            prev_value +
            (next_value - prev_value)
            * (EXTRACT(EPOCH FROM (event_dts - prev_time)) /
               NULLIF(EXTRACT(EPOCH FROM (next_time - prev_time)), 0))
        ELSE prev_value  -- optional: forward-fill if no next_value
    END AS value_interpolated
FROM neighbors
ORDER BY event_dts;


*/
