{{ config(
    materialized='table',
    tags=['interview']
) }}


-- note: the entire code was generated via ChatGPT
-- for the Snowflake dialect

-- Step 1: Determine the min and max event_dts from the source
WITH date_bounds AS (
    SELECT
        MIN(event_dts)::date AS min_date,
        MAX(event_dts)::date AS max_date
    FROM {{ ref('interview_model_ehs_out') }}
),

-- Step 2: Generate a sequence of dates between min and max
date_sequence AS (
    SELECT
        DATEADD(day, seq4(), min_date) AS event_dt
    FROM date_bounds,
         TABLE(GENERATOR(ROWCOUNT => DATEDIFF(day, min_date, max_date) + 1))
)

-- Step 3: Enrich with standard date attributes
SELECT
    event_dt,
    YEAR(event_dt)  AS year,
    MONTH(event_dt) AS month,
    DAY(event_dt)   AS day,
    WEEK(event_dt)  AS week
FROM date_sequence
ORDER BY event_dt

/*
materialized as a table since its a small and static
table that will rarely change; tables speed up executiom
when joining

*/
