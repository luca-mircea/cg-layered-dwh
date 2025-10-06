{{ config(tags=['interview']) }}


-- please see additional notes in 2_ehs/interview_model_ehs_in_SITE1.sql

-- TODO: Map RHS SITE 2 to the standard EHS_IN schema.
-- Output columns (explicit only):
--   customer_short_code, dc_site_code, asset_id, event_dts (TIMESTAMP), datapoint, metric_value (FLOAT)
-- Guidance:
-- 1) Select only the required columns from {{ ref('interview_model_rhs_SITE2') }} (no SELECT *).
-- 2) Impute / calculate the missing  minute level points from rhs (there are holes in the data) and rationalize your missing value calucation approach
-- 3) Standardize datapoint names by joining the seed {{ ref('interview_datapoint_map') }} on
--    (customer_short_code, dc_site_code, source_datapoint) and output the "standard_datapoint" as "datapoint".
-- 4) Ensure safe typing with TRY_CAST for timestamps and numeric values where appropriate.
-- 5) Add/verify schema tests in interview_model_ehs_in.yml (not_null + unique grain).

SELECT
    rhss2.tenant_code                                             AS customer_short_code,
    rhss2.site_code                                               AS dc_site_code,
    rhss2.device_id                                               AS asset_id,
    -- no need to convert again since we did it in the previous layer
    COALESCE(rhss2.ts,
        MAX(rhss2.ts) OVER (
            PARTITION BY
            rhss2.tenant_code, rhss2.site_code, rhss2.device_id)) AS event_dts,
    idm.standard_datapoint                                        AS datapoint,
    rhss2.value                                                   AS metric_value -- converted to float in the previous layer
FROM {{ ref('interview_model_rhs_SITE2') }} AS rhss1
LEFT JOIN {{ ref('interview_datapoint_map') }} AS idm
ON idm.customer_short_code = rhss2.tenant_code
AND idm.dc_site_code = rhss2.site_code
AND idm.source_datapoint = rhss2.datapoint
