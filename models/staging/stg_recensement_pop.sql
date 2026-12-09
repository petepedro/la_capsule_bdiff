WITH source AS (
    SELECT *
    FROM {{ source('incendies_corse_raw', 'recensement_pop_raw') }}
    WHERE UPPER(TRIM(departement)) IN ('2A', '2B')
),

cleaned AS (
    SELECT
        UPPER(TRIM(code_insee)) AS code_insee,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2023, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2023,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2022, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2022,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2021, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2021,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2020, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2020,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2019, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2019,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2018, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2018,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2017, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2017,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2016, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2016,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2015, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2015,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2014, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2014,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2013, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2013,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2012, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2012,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2011, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2011,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2010, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2010,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2009, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2009,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2008, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2008,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2007, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2007,
        SAFE_CAST(NULLIF(TRANSLATE(pmun_2006, ' \u00A0\u202F', ''), '') AS INT64) AS pop_2006,
        SAFE_CAST(NULLIF(TRANSLATE(psdc_1999, ' \u00A0\u202F', ''), '') AS INT64) AS pop_1999,
        SAFE_CAST(NULLIF(TRANSLATE(psdc_1990, ' \u00A0\u202F', ''), '') AS INT64) AS pop_1990,
        SAFE_CAST(NULLIF(TRANSLATE(psdc_1982, ' \u00A0\u202F', ''), '') AS INT64) AS pop_1982,
        SAFE_CAST(NULLIF(TRANSLATE(psdc_1975, ' \u00A0\u202F', ''), '') AS INT64) AS pop_1975,
        SAFE_CAST(NULLIF(TRANSLATE(psdc_1968, ' \u00A0\u202F', ''), '') AS INT64) AS pop_1968
    FROM source
)

SELECT
    code_insee,
    CAST(RIGHT(annee_col, 4) AS INT64) AS annee,
    population
FROM cleaned
UNPIVOT INCLUDE NULLS (
    population FOR annee_col IN (
        pop_2023, pop_2022, pop_2021, pop_2020, pop_2019, pop_2018,
        pop_2017, pop_2016, pop_2015, pop_2014, pop_2013, pop_2012,
        pop_2011, pop_2010, pop_2009, pop_2008, pop_2007, pop_2006,
        pop_1999, pop_1990, pop_1982, pop_1975, pop_1968
    )
)