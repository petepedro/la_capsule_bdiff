SELECT
    UPPER(TRIM(num_dep)) AS num_departement,
    TRIM(nom_dep) AS nom_departement,
    DATE(date) AS date_publication,
    DATE_ADD(DATE(date), INTERVAL 1 DAY) AS date_prevision,
    SAFE_CAST(niveau_j1 AS INT64) AS niveau_j_plus_1,
    SAFE_CAST(niveau_j2 AS INT64) AS niveau_j_plus_2
FROM {{ source('incendies_corse_raw', 'meteo_foret_raw') }}
WHERE UPPER(TRIM(num_dep)) IN ('2A', '2B')