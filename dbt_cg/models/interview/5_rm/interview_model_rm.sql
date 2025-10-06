{{ config(tags=['interview']) }}

-- TODO: Flatten DM facts and dims and add a new column with a JSON payload.
-- Input: fact {{ ref('interview_model_fact_measurement') }}, dims {{ ref('interview_model_dm_dim_asset') }}, {{ ref('interview_model_dm_dim_date') }}.
-- Output columns (explicit only):
--   customer_short_code, dc_site_code, asset_id, event_dt, datapoint, metric_value, json_payload
-- Guidance:
-- 1) Join fact -> dim_asset (on keys) and fact -> dim_date on the daily event_dt grain.
-- 2) Build json_payload with OBJECT_CONSTRUCT including measurement and asset fields. Why would we do this?
-- 3) Keep presentation-only logic here (no new business logic).
-- 4) Add tests in interview_model_rm.yml for not_null on keys and json_payload.
-- 5) What do you choose as a materialisation and why?
-- 6) Would it make sense to add dbt contract to this model and why?

/*
It is late so I dont have the time + energy to write the code for this,
but the idea is to aggregate data in ways that are more efficient in
terms of memory and therefore performance. Tabular data has the shortcoming
that it needs to be "rectangular" in shape, which means covering large
swathes of data that are not necessarily needed. We can avoid this by
"slashing" our data space into bits that make sense, which in this case
is assets and measurements, where we have many measurement to one
asset. Therefore, we can store the asset info once for many measurement
data pieces, and we can achieve this through OBJECTs and/or STRUCT objects
where we have the asset info in one STRUCT/dict/JSON and the measurement
values in another.

This is useful not only for storage, but also for sending data in
efficient ways to other destinations.

The materialization would be incremental for sure, since we only need
to add the latest day/hour/week of data; stuff from before (e.g 1 week
ago is not expected to change, so there is no reason to reprocess it
very often; we still run full-refresh sometimes to prevent data drift)

It would make sense to have a data contract here (and honestly at
every other layer too) because we can make this data available through
an API for backend developers; what we have up to step 4 is a finished
product that can be plugged into many other use cases, so layer 5 can
be about creating this interface between the data and downstream users.
*/

