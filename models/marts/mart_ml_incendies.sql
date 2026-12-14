{{
    config(
        materialized='table',
        cluster_by=['annee', 'code_insee']
    )
}}

WITH meteo_enrichie AS (
    -- Calcul des indicateurs météo et cumuls de pluie glissants au grain (commune x jour)
    -- Exclusion des colonnes de distance stations (dist_km_*) et vigilance 2024-2025
    SELECT
        id_meteo,
        code_insee,
        date,
        temperature_min_c,
        temperature_max_c,
        temperature_moyenne_c,
        humidite_min_pct,
        humidite_max_pct,
        humidite_moyenne_pct,
        vent_moyen_ms,
        rafale_max_ms AS vent_rafale_max_ms,
        precipitations_mm,
        occurrence_orage,
        occurrence_eclair,

        -- Indice d'Angström (plus la valeur est faible, plus le risque météo de départ de feu est élevé)
        ROUND(
            (humidite_max_pct / 20.0) + ((27.0 - temperature_max_c) / 10.0),
            3
        ) AS indice_angstrom,

        -- Cumuls de précipitations antécédentes (J-7, J-15, J-30 hors jour J pour éviter fuite de données)
        ROUND(
            SUM(COALESCE(precipitations_mm, 0)) OVER (
                PARTITION BY code_insee
                ORDER BY UNIX_DATE(date)
                RANGE BETWEEN 7 PRECEDING AND 1 PRECEDING
            ),
            2
        ) AS pluie_cumul_7j,

        ROUND(
            SUM(COALESCE(precipitations_mm, 0)) OVER (
                PARTITION BY code_insee
                ORDER BY UNIX_DATE(date)
                RANGE BETWEEN 15 PRECEDING AND 1 PRECEDING
            ),
            2
        ) AS pluie_cumul_15j,

        ROUND(
            SUM(COALESCE(precipitations_mm, 0)) OVER (
                PARTITION BY code_insee
                ORDER BY UNIX_DATE(date)
                RANGE BETWEEN 30 PRECEDING AND 1 PRECEDING
            ),
            2
        ) AS pluie_cumul_30j

    FROM {{ ref('dim_meteo') }}
),

occupation_sol_pct AS (
    -- Conversion des surfaces CORINE Land Cover (ha) en part (%) de la superficie communale
    -- Les NULL antérieurs à 1990 sont conservés pour éviter tout faux zéro
    SELECT
        o.id_occupation_sol,
        o.code_insee,
        o.annee,
        o.clc_1_artificialise_ha,
        o.clc_2_agricole_ha,
        o.clc_31_forets_ha,
        o.clc_32_maquis_arbustif_ha,
        o.clc_33_espaces_ouverts_ha,
        o.clc_323_maquis_ha,
        o.clc_4_zones_humides_ha,
        ROUND((o.clc_1_artificialise_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_1_artificialise,
        ROUND((o.clc_2_agricole_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_2_agricole,
        ROUND((o.clc_31_forets_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_31_forets,
        ROUND((o.clc_32_maquis_arbustif_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_32_maquis_arbustif,
        ROUND((o.clc_33_espaces_ouverts_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_33_espaces_ouverts,
        ROUND((o.clc_323_maquis_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_323_maquis,
        ROUND((o.clc_4_zones_humides_ha / NULLIF(c.surface_ha, 0)) * 100, 2) AS pct_clc_4_zones_humides
    FROM {{ ref('dim_occupation_sol') }} AS o
    INNER JOIN {{ ref('dim_communes') }} AS c
        ON o.code_insee = c.code_insee
),

occupation_sol_enrichie AS (
    -- Structuration des classes de végétation combustible à partir des parts (%) calculées
    SELECT
        id_occupation_sol,
        code_insee,
        annee,
        clc_1_artificialise_ha,
        clc_2_agricole_ha,
        clc_31_forets_ha,
        clc_32_maquis_arbustif_ha,
        clc_33_espaces_ouverts_ha,
        clc_323_maquis_ha,
        clc_4_zones_humides_ha,
        pct_clc_1_artificialise,
        pct_clc_2_agricole,
        pct_clc_31_forets,
        pct_clc_32_maquis_arbustif,
        pct_clc_33_espaces_ouverts,
        pct_clc_323_maquis,
        pct_clc_4_zones_humides,

        -- Part de maquis / végétation arbustive (clc_32)
        CASE
            WHEN pct_clc_32_maquis_arbustif IS NULL THEN NULL
            WHEN pct_clc_32_maquis_arbustif < 20 THEN '1 - Petite (< 20%)'
            WHEN pct_clc_32_maquis_arbustif < 50 THEN '2 - Moyenne (20-50%)'
            ELSE '3 - Grande (>= 50%)'
        END AS categorie_maquis_arbustif,

        -- Part de forêt (clc_31)
        CASE
            WHEN pct_clc_31_forets IS NULL THEN NULL
            WHEN pct_clc_31_forets < 20 THEN '1 - Petite (< 20%)'
            WHEN pct_clc_31_forets < 50 THEN '2 - Moyenne (20-50%)'
            ELSE '3 - Grande (>= 50%)'
        END AS categorie_forets,

        -- Part de maquis sclérophylle (clc_323)
        CASE
            WHEN pct_clc_323_maquis IS NULL THEN NULL
            WHEN pct_clc_323_maquis < 20 THEN '1 - Petite (< 20%)'
            WHEN pct_clc_323_maquis < 50 THEN '2 - Moyenne (20-50%)'
            ELSE '3 - Grande (>= 50%)'
        END AS categorie_maquis,

        -- Cumul combustible forêt + maquis arbustif (%)
        CASE
            WHEN pct_clc_31_forets IS NULL AND pct_clc_32_maquis_arbustif IS NULL THEN NULL
            ELSE ROUND(COALESCE(pct_clc_31_forets, 0) + COALESCE(pct_clc_32_maquis_arbustif, 0), 2)
        END AS part_maquis_arbustif_foret,

        -- Cumul combustible forêt + maquis sclérophylle (%)
        CASE
            WHEN pct_clc_31_forets IS NULL AND pct_clc_323_maquis IS NULL THEN NULL
            ELSE ROUND(COALESCE(pct_clc_31_forets, 0) + COALESCE(pct_clc_323_maquis, 0), 2)
        END AS part_maquis_foret,

        -- Catégorie d'occupation du sol dominante sur la commune (clc_323 retenu pour le maquis afin d'éviter le double comptage avec clc_32)
        CASE
            WHEN pct_clc_31_forets IS NULL
             AND pct_clc_323_maquis IS NULL
             AND pct_clc_33_espaces_ouverts IS NULL
             AND pct_clc_2_agricole IS NULL
             AND pct_clc_1_artificialise IS NULL
             AND pct_clc_4_zones_humides IS NULL THEN NULL
            WHEN COALESCE(pct_clc_323_maquis, -1) >= GREATEST(
                COALESCE(pct_clc_31_forets, -1),
                COALESCE(pct_clc_33_espaces_ouverts, -1),
                COALESCE(pct_clc_2_agricole, -1),
                COALESCE(pct_clc_1_artificialise, -1),
                COALESCE(pct_clc_4_zones_humides, -1)
            ) THEN '323_Maquis'
            WHEN COALESCE(pct_clc_31_forets, -1) >= GREATEST(
                COALESCE(pct_clc_323_maquis, -1),
                COALESCE(pct_clc_33_espaces_ouverts, -1),
                COALESCE(pct_clc_2_agricole, -1),
                COALESCE(pct_clc_1_artificialise, -1),
                COALESCE(pct_clc_4_zones_humides, -1)
            ) THEN '31_Forêts'
            WHEN COALESCE(pct_clc_2_agricole, -1) >= GREATEST(
                COALESCE(pct_clc_31_forets, -1),
                COALESCE(pct_clc_323_maquis, -1),
                COALESCE(pct_clc_33_espaces_ouverts, -1),
                COALESCE(pct_clc_1_artificialise, -1),
                COALESCE(pct_clc_4_zones_humides, -1)
            ) THEN '2_Zones agricoles'
            WHEN COALESCE(pct_clc_33_espaces_ouverts, -1) >= GREATEST(
                COALESCE(pct_clc_31_forets, -1),
                COALESCE(pct_clc_323_maquis, -1),
                COALESCE(pct_clc_2_agricole, -1),
                COALESCE(pct_clc_1_artificialise, -1),
                COALESCE(pct_clc_4_zones_humides, -1)
            ) THEN '33_Espaces_ouverts'
            WHEN COALESCE(pct_clc_4_zones_humides, -1) >= GREATEST(
                COALESCE(pct_clc_31_forets, -1),
                COALESCE(pct_clc_323_maquis, -1),
                COALESCE(pct_clc_33_espaces_ouverts, -1),
                COALESCE(pct_clc_2_agricole, -1),
                COALESCE(pct_clc_1_artificialise, -1)
            ) THEN '4_Zones humides'
            ELSE '1_Zones urbaines et artificialisées'
        END AS occupation_dominante

    FROM occupation_sol_pct
),

feux_annuels_commune AS (
    -- Agrégation annuelle par commune pour calculer l'historique glissant sur les 5 années précédentes
    SELECT
        f.code_insee,
        d.annee,
        COUNT(f.id_incendie) AS nb_feux_annee,
        SUM(f.surface_parcourue_ha) AS surface_brulee_annee
    FROM {{ ref('fait_incendies') }} AS f
    INNER JOIN {{ ref('dim_dates') }} AS d
        ON f.date_heure = d.date_heure
    GROUP BY f.code_insee, d.annee
),

histo_communes_5ans AS (
    SELECT
        code_insee,
        annee,
        -- Fenêtre stricte [A-5 ; A-1] : exclut l'année A en cours pour éviter fuite temporelle
        COALESCE(
            SUM(nb_feux_annee) OVER (
                PARTITION BY code_insee
                ORDER BY annee
                RANGE BETWEEN 5 PRECEDING AND 1 PRECEDING
            ),
            0
        ) AS nb_feux_5ans_avant,

        ROUND(
            COALESCE(
                SUM(surface_brulee_annee) OVER (
                    PARTITION BY code_insee
                    ORDER BY annee
                    RANGE BETWEEN 5 PRECEDING AND 1 PRECEDING
                ),
                0
            ),
            4
        ) AS surface_brulee_5ans_avant
    FROM feux_annuels_commune
)

SELECT
    -- 1. Identifiant & variables cibles (à isoler comme y en ML, exclure de X)
    f.id_incendie,
    f.surface_parcourue_ha,
    f.taille_incendie,
    CASE
        WHEN f.surface_parcourue_ha >= 10 THEN 1
        ELSE 0
    END AS cible_grand_feu,
    CASE
        WHEN f.surface_parcourue_ha >= 10 THEN 'Grand feu (>= 10 ha)'
        ELSE 'Petit feu (< 10 ha)'
    END AS categorie_feu_binaire,

    -- 2. Dimensions temporelles
    f.date_heure,
    d.annee,
    d.mois,
    d.saison,
    EXTRACT(HOUR FROM f.date_heure) AS heure_depart_feu,
    CASE
        WHEN EXTRACT(HOUR FROM f.date_heure) BETWEEN 0 AND 5 THEN 'nuit'
        WHEN EXTRACT(HOUR FROM f.date_heure) BETWEEN 6 AND 11 THEN 'matin'
        WHEN EXTRACT(HOUR FROM f.date_heure) BETWEEN 12 AND 18 THEN 'apres_midi'
        ELSE 'soiree'
    END AS tranche_horaire_feu,

    -- 3. Géographie & historique communal (dim_communes + histo 5 ans)
    f.code_insee,
    c.nom_commune,
    c.num_departement,
    c.latitude,
    c.longitude,
    c.altitude,
    c.surface_ha AS surface_commune_ha,
    COALESCE(h.nb_feux_5ans_avant, 0) AS nb_feux_5ans_avant,
    COALESCE(h.surface_brulee_5ans_avant, 0) AS surface_brulee_5ans_avant,

    -- 4. Démographie au moment de l'incendie (dim_pop_densite)
    p.population,
    p.densite_hab_km2,
    p.classe_population,
    p.classe_densite,

    -- 5. Occupation du sol (surfaces en ha, parts en %, classes et indice WUI)
    o.clc_1_artificialise_ha,
    o.clc_2_agricole_ha,
    o.clc_31_forets_ha,
    o.clc_32_maquis_arbustif_ha,
    o.clc_33_espaces_ouverts_ha,
    o.clc_323_maquis_ha,
    o.clc_4_zones_humides_ha,
    o.pct_clc_1_artificialise,
    o.pct_clc_2_agricole,
    o.pct_clc_31_forets,
    o.pct_clc_32_maquis_arbustif,
    o.pct_clc_33_espaces_ouverts,
    o.pct_clc_323_maquis,
    o.pct_clc_4_zones_humides,
    o.categorie_maquis,
    o.categorie_maquis_arbustif,
    o.categorie_forets,
    o.part_maquis_foret,
    o.part_maquis_arbustif_foret,
    o.occupation_dominante,

    -- Indice d'interface habitat-forêt (WUI) : croise pression humaine (log densité) et part de végétation combustible
    CASE
        WHEN p.densite_hab_km2 IS NULL OR o.part_maquis_arbustif_foret IS NULL THEN NULL
        ELSE ROUND(LN(1 + p.densite_hab_km2) * (o.part_maquis_arbustif_foret / 100.0), 3)
    END AS indice_interface_wui,

    -- 6. Cause (attention : ~77% 'Inconnue', à traiter avec précaution en ML)
    ca.cause,

    -- 7. Météo du jour J et sécheresse antécédente (sans distances stations)
    m.temperature_min_c,
    m.temperature_max_c,
    m.temperature_moyenne_c,
    m.humidite_min_pct,
    m.humidite_max_pct,
    m.humidite_moyenne_pct,
    m.vent_moyen_ms,
    m.vent_rafale_max_ms,
    m.precipitations_mm,
    m.indice_angstrom,
    m.pluie_cumul_7j,
    m.pluie_cumul_15j,
    m.pluie_cumul_30j,
    m.occurrence_orage,
    m.occurrence_eclair,

    CASE
        WHEN m.temperature_max_c IS NULL THEN NULL
        WHEN m.temperature_max_c >= 30 THEN 1
        ELSE 0
    END AS is_temperature_plus_30,

    CASE
        WHEN m.temperature_max_c IS NULL THEN NULL
        WHEN m.temperature_max_c >= 30 THEN 'Grande chaleur (>= 30°)'
        ELSE 'Moins chaud (< 30°)'
    END AS categorie_temp_plus_30_binaire,

    CASE
        WHEN m.vent_moyen_ms IS NULL THEN NULL
        WHEN (m.vent_moyen_ms * 3.6) >= 30 THEN 1
        ELSE 0
    END AS is_vent_plus_30,

    CASE
        WHEN m.vent_moyen_ms IS NULL THEN NULL
        WHEN (m.vent_moyen_ms * 3.6) >= 30 THEN 'Vent fort (>= 30 km/h)'
        ELSE 'Vent modéré (< 30 km/h)'
    END AS categorie_vent_plus_30_binaire,

    CASE
        WHEN m.humidite_min_pct IS NULL THEN NULL
        WHEN m.humidite_min_pct < 30 THEN 1
        ELSE 0
    END AS is_humidite_moins_30,

    CASE
        WHEN m.humidite_min_pct IS NULL THEN NULL
        WHEN m.humidite_min_pct >= 30 THEN 'Forte humidité (>= 30%)'
        ELSE 'Faible humidité (< 30%)'
    END AS categorie_humidite_moins_30_binaire

FROM {{ ref('fait_incendies') }} AS f
INNER JOIN {{ ref('dim_dates') }} AS d
    ON f.date_heure = d.date_heure
INNER JOIN {{ ref('dim_communes') }} AS c
    ON f.code_insee = c.code_insee
LEFT JOIN {{ ref('dim_pop_densite') }} AS p
    ON f.id_pop_densite = p.id_pop_densite
LEFT JOIN {{ ref('dim_causes_incendies') }} AS ca
    ON f.id_cause = ca.id_cause
LEFT JOIN occupation_sol_enrichie AS o
    ON f.id_occupation_sol = o.id_occupation_sol
LEFT JOIN meteo_enrichie AS m
    ON f.id_meteo = m.id_meteo
LEFT JOIN histo_communes_5ans AS h
    ON f.code_insee = h.code_insee
   AND d.annee = h.annee