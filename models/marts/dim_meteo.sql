{{ config(
    materialized='table',
    cluster_by=['code_insee', 'date']
) }}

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
    niveau_risque_avant_veille

FROM {{ ref('int_meteo_enrichie') }}