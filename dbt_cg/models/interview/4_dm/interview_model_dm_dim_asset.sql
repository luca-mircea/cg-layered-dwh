{{ config(tags=['interview']) }}

-- TODO: Create an asset dimension by unioning CHLR and CRAH BC models.
-- Guidance:
-- 1) Union {{ ref('interview_bc_dcasset_chlr') }} and {{ ref('interview_bc_dcasset_crah') }}.
-- 2) Keys: (customer_short_code, dc_site_code, asset_id).
-- 3) Include asset attributes: asset_type, manufacturer, model, commissioning_date, capacity_kw.
-- 4) Add tests in interview_dm.yml: not_null + unique on the keys above.
-- 5) What do you choose as a materialisation and why?

/*
The materialization is either a table or a view. I would go for
table, since it is a super small model and doesnt occupy much
storage space. However, if this data is queried very rarely and
we dont need to run it very often, we could also build it as a view.

Building it as a view could also make sense if we want to make sure
that this table always represents the latest version of the data
available in the source tables
*/


SELECT
    customer_short_code,
    dc_site_code,
    asset_id,
    asset_type,
    manufacturer,
    model,
    commissioning_date,
    capacity_kw
FROM {{ ref('interview_bc_dcasset_chlr') }}

UNION ALL

SELECT
    customer_short_code,
    dc_site_code,
    asset_id,
    asset_type,
    manufacturer,
    model,
    commissioning_date,
    capacity_kw
FROM {{ ref('interview_bc_dcasset_crah') }}
