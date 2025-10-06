{{ config(tags=['interview']) }}

-- please see notes in 3_int/interview_bc_dcasset_chlr.sql

WITH unique_assets AS (
    SELECT
        customer_short_code,
        dc_site_code,
        asset_id
    FROM {{ ref('interview_model_ehs_out') }}
    GROUP BY 1,2,3
),
asset_dimensions AS (
    SELECT
        customer_short_code,
        dc_site_code,
        asset_id,
        asset_type,
        manufacturer,
        model,
        commissioning_date,
        capacity_kw
    FROM {{ ref('interview_asset_metadata') }}
    WHERE asset_type = 'CRAH'
    GROUP BY 1,2,3
)

SELECT
    ua.customer_short_code,
    ua.dc_site_code,
    ua.asset_id,
    ad.asset_type,
    ad.manufacturer,
    ad.model,
    ad.commissioning_date,
    ad.capacity_kw
FROM unique_assets AS ua
LEFT JOIN asset_dimensions AS ad
ON ua.customer_short_code = ad.customer_short_code
AND ua.dc_site_code = ad.dc_site_code
AND ua.asset_id = ad.asset_id
