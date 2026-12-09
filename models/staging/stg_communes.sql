SELECT
    UPPER(TRIM(code_insee)) AS code_insee,
    TRIM(nom_standard) AS nom_commune,
    UPPER(TRIM(dep_code)) AS num_departement,
    SAFE_CAST(latitude_centre AS FLOAT64) AS latitude,
    SAFE_CAST(longitude_centre AS FLOAT64) AS longitude,
    SAFE_CAST(ROUND(altitude_centre) AS INT64) AS altitude_centre,
    SAFE_CAST(superficie_ha AS FLOAT64) AS surface_ha
FROM {{ source('incendies_corse_raw', 'communes_raw') }}
WHERE UPPER(TRIM(dep_code)) IN ('2A', '2B')