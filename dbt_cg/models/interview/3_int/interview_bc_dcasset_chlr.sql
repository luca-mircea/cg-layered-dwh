{{ config(tags=['interview']) }}

-- note: this code is pretty much identical with
-- that in interview_bc_dcasset_crah, so I should
-- use a macro. however, to reduce time consumption
-- I prefer copy/pasting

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
    WHERE asset_type = 'CHLR'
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
LEFT JOIN asset_dimensions AS ad -- note: we could also inner join to auto-drop missing vals
ON ua.customer_short_code = ad.customer_short_code
AND ua.dc_site_code = ad.dc_site_code
AND ua.asset_id = ad.asset_id

/*
To deal with changing metadata (i.e. slowly changing dimensions)
there are two main ways: we either let it be overwritten and dont
mind it (e.g. if we only need the customers address to send stuff
but not for analysis, in which case there is no need to keep the
old one) or we keep both values. Keeping both values can be done
in multiple ways:
- we either keep new and old with a flag that is 1 for the
    active value and 0 otherwise
- we keep all values with the timestamps between which they
    were active (probably best fit for us, since might like
    to link these to measurements across time indifferent
    of the exact device used for measurement)
- we keep one table with the current values and use it
    for "production" use cases and another table with the
    previous dimensions and the timestamps between which they
    were active (also a good fit for us if we need to keep
    one row per asset, in which case it only makes sense
    to keep the current one)

*/
