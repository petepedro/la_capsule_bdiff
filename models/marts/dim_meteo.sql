{{ config(
    materialized='table',
    cluster_by=['code_insee', 'date']
) }}

WITH meteo_flags AS (
    SELECT
        *,
        CASE
            WHEN temperature_max_c IS NULL THEN NULL
            WHEN temperature_max_c >= 30 THEN 1
            ELSE 0
        END AS is_temp_30,
        CASE
            WHEN vent_moyen_ms IS NULL THEN NULL
            WHEN (vent_moyen_ms * 3.6) >= 30 THEN 1
            ELSE 0
        END AS is_vent_30,
        CASE
            WHEN humidite_min_pct IS NULL THEN NULL
            WHEN humidite_min_pct < 30 THEN 1
            ELSE 0
        END AS is_hum_30
    FROM {{ ref('int_meteo_enrichie') }}
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['code_insee', 'date']) }} AS id_meteo,
    code_insee,
    date,

    -- 22 indicateurs météo Météo France
    precipitations_mm,
    duree_precipitations_min,
    temperature_min_c,
    temperature_max_c,
    temperature_moyenne_c,
    temperature_moyenne_min_max_c,
    vent_moyen_ms,
    vent_max_horaire_ms,
    rafale_max_ms,
    rafale_max_3s_ms,
    rayonnement_global_j_cm2,
    rayonnement_direct_j_cm2,
    humidite_min_pct,
    humidite_max_pct,
    humidite_moyenne_pct,
    duree_humidite_inf_40_min,
    duree_humidite_sup_80_min,
    occurrence_orage,
    occurrence_rosee,
    occurrence_gelee,
    occurrence_fumee,
    occurrence_eclair,

    -- calcul du cumul de pluie sur les 30 derniers jours
    pluie_cumul_30j,
    CASE
        WHEN pluie_cumul_30j IS NULL THEN '5 - Non renseigné'
        WHEN pluie_cumul_30j < 5 THEN '1 - Très sec (< 5 mm)'
        WHEN pluie_cumul_30j < 20 THEN '2 - Sec (5 à 19,9 mm)'
        WHEN pluie_cumul_30j < 50 THEN '3 - Modéré (20 à 49,9 mm)'
        ELSE '4 - Humide (>= 50 mm)'
    END AS tranche_pluie_30j,

    -- 22 distances station-commune (km)
    dist_km_precipitations,
    dist_km_duree_precipitations,
    dist_km_temperature_min,
    dist_km_temperature_max,
    dist_km_temperature_moyenne,
    dist_km_temperature_moyenne_min_max,
    dist_km_vent_moyen,
    dist_km_vent_max_horaire,
    dist_km_rafale_max,
    dist_km_rafale_max_3s,
    dist_km_rayonnement_global,
    dist_km_rayonnement_direct,
    dist_km_humidite_min,
    dist_km_humidite_max,
    dist_km_humidite_moyenne,
    dist_km_duree_humidite_inf_40,
    dist_km_duree_humidite_sup_80,
    dist_km_occurrence_orage,
    dist_km_occurrence_rosee,
    dist_km_occurrence_gelee,
    dist_km_occurrence_fumee,
    dist_km_occurrence_eclair,

    -- Vigilance Météo Forêt (2024-2025)
    niveau_j_plus_1,
    niveau_j_plus_2,
    niveau_risque_veille,
    niveau_risque_avant_veille,

    -- Catégories "30-30-30"
    is_temp_30,
    is_vent_30,
    is_hum_30,
    (is_temp_30 + is_vent_30 + is_hum_30) AS nb_criteres_30,
    CASE
        WHEN is_temp_30 IS NULL OR is_vent_30 IS NULL OR is_hum_30 IS NULL THEN '8 - Non renseigné'
        WHEN is_temp_30 = 0 AND is_vent_30 = 0 AND is_hum_30 = 0 THEN '0 - Aucun seuil (Réf.)'
        WHEN is_temp_30 = 1 AND is_vent_30 = 0 AND is_hum_30 = 0 THEN '1 - Chaud (>= 30°C)'
        WHEN is_temp_30 = 0 AND is_vent_30 = 1 AND is_hum_30 = 0 THEN '2 - Venteux (>= 30 km/h)'
        WHEN is_temp_30 = 0 AND is_vent_30 = 0 AND is_hum_30 = 1 THEN '3 - Sec (< 30%)'
        WHEN is_temp_30 = 1 AND is_vent_30 = 1 AND is_hum_30 = 0 THEN '4 - Chaud + Venteux'
        WHEN is_temp_30 = 1 AND is_vent_30 = 0 AND is_hum_30 = 1 THEN '5 - Chaud + Sec'
        WHEN is_temp_30 = 0 AND is_vent_30 = 1 AND is_hum_30 = 1 THEN '6 - Venteux + Sec'
        ELSE '7 - Chaud + Venteux + Sec'
    END AS combinaison_30_30_30
FROM meteo_flags