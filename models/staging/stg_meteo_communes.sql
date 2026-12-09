{{ config(materialized='view') }} -- exception à la règle car materialisation (table) près de 7M de lignes --> coûte cher en espace de stockage

SELECT
    UPPER(TRIM(CAST(code_insee AS STRING))) AS code_insee,
    SAFE_CAST(date AS DATE) AS date,

    -- Précipitations
    SAFE_CAST(RR AS FLOAT64) AS precipitations_mm,
    SAFE_CAST(DRR AS FLOAT64) AS duree_precipitations_min,

    -- Températures
    SAFE_CAST(TN AS FLOAT64) AS temperature_min_c,
    SAFE_CAST(TX AS FLOAT64) AS temperature_max_c,
    SAFE_CAST(TM AS FLOAT64) AS temperature_moyenne_c,
    SAFE_CAST(TNTXM AS FLOAT64) AS temperature_moyenne_min_max_c,

    -- Vent
    SAFE_CAST(FFM AS FLOAT64) AS vent_moyen_ms,
    SAFE_CAST(FXY AS FLOAT64) AS vent_max_horaire_ms,
    SAFE_CAST(FXI AS FLOAT64) AS rafale_max_ms,
    SAFE_CAST(FXI3S AS FLOAT64) AS rafale_max_3s_ms,

    -- Rayonnement
    SAFE_CAST(GLOT AS FLOAT64) AS rayonnement_global_j_cm2,
    SAFE_CAST(DIRT AS FLOAT64) AS rayonnement_direct_j_cm2,

    -- Humidité
    SAFE_CAST(UN AS FLOAT64) AS humidite_min_pct,
    SAFE_CAST(UX AS FLOAT64) AS humidite_max_pct,
    SAFE_CAST(UM AS FLOAT64) AS humidite_moyenne_pct,
    SAFE_CAST(DHUMI40 AS FLOAT64) AS duree_humidite_inf_40_min,
    SAFE_CAST(DHUMI80 AS FLOAT64) AS duree_humidite_sup_80_min,

    -- Occurrences phénomènes (0 ou 1)
    SAFE_CAST(ORAG AS INT64) AS occurrence_orage,
    SAFE_CAST(ROSEE AS INT64) AS occurrence_rosee,
    SAFE_CAST(GELEE AS INT64) AS occurrence_gelee,
    SAFE_CAST(FUMEE AS INT64) AS occurrence_fumee,
    SAFE_CAST(ECLAIR AS INT64) AS occurrence_eclair,

    -- Distances station-commune (km)
    SAFE_CAST(dist_km_RR AS FLOAT64) AS dist_km_precipitations,
    SAFE_CAST(dist_km_DRR AS FLOAT64) AS dist_km_duree_precipitations,
    SAFE_CAST(dist_km_TN AS FLOAT64) AS dist_km_temperature_min,
    SAFE_CAST(dist_km_TX AS FLOAT64) AS dist_km_temperature_max,
    SAFE_CAST(dist_km_TM AS FLOAT64) AS dist_km_temperature_moyenne,
    SAFE_CAST(dist_km_TNTXM AS FLOAT64) AS dist_km_temperature_moyenne_min_max,
    SAFE_CAST(dist_km_FFM AS FLOAT64) AS dist_km_vent_moyen,
    SAFE_CAST(dist_km_FXY AS FLOAT64) AS dist_km_vent_max_horaire,
    SAFE_CAST(dist_km_FXI AS FLOAT64) AS dist_km_rafale_max,
    SAFE_CAST(dist_km_FXI3S AS FLOAT64) AS dist_km_rafale_max_3s,
    SAFE_CAST(dist_km_GLOT AS FLOAT64) AS dist_km_rayonnement_global,
    SAFE_CAST(dist_km_DIRT AS FLOAT64) AS dist_km_rayonnement_direct,
    SAFE_CAST(dist_km_UN AS FLOAT64) AS dist_km_humidite_min,
    SAFE_CAST(dist_km_UX AS FLOAT64) AS dist_km_humidite_max,
    SAFE_CAST(dist_km_UM AS FLOAT64) AS dist_km_humidite_moyenne,
    SAFE_CAST(dist_km_DHUMI40 AS FLOAT64) AS dist_km_duree_humidite_inf_40,
    SAFE_CAST(dist_km_DHUMI80 AS FLOAT64) AS dist_km_duree_humidite_sup_80,
    SAFE_CAST(dist_km_ORAG AS FLOAT64) AS dist_km_occurrence_orage,
    SAFE_CAST(dist_km_ROSEE AS FLOAT64) AS dist_km_occurrence_rosee,
    SAFE_CAST(dist_km_GELEE AS FLOAT64) AS dist_km_occurrence_gelee,
    SAFE_CAST(dist_km_FUMEE AS FLOAT64) AS dist_km_occurrence_fumee,
    SAFE_CAST(dist_km_ECLAIR AS FLOAT64) AS dist_km_occurrence_eclair

FROM {{ source('incendies_corse_raw', 'meteo_communes_1973_2025') }}
WHERE LEFT(UPPER(TRIM(CAST(code_insee AS STRING))), 2) IN ('2A', '2B')
  AND LENGTH(TRIM(CAST(code_insee AS STRING))) = 5
  AND SAFE_CAST(date AS DATE) IS NOT NULL