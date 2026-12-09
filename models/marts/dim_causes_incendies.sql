WITH causes AS (
    SELECT DISTINCT cause
    FROM {{ ref('stg_bdiff') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['cause']) }} AS id_cause,
    cause
FROM causes