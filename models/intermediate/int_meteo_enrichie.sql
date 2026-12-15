-- croise les relevés météo quotidiens (1973–2025) avec le niveau de vigilance de la météo forêt (2024–2025) avec date = date_prevision
-- calcule le risque_veille ($J-1$) et risque_avant_veille ($J-2$) par jointure datée sur stg_meteo_foret

WITH meteo_communes AS (
    SELECT *
    FROM {{ ref('stg_meteo_communes') }}
),

communes AS (
    SELECT
        code_insee,
        num_departement
    FROM {{ ref('stg_communes') }}
),

meteo_foret AS (
    SELECT
        num_departement,
        date_publication,
        niveau_j_plus_1,
        niveau_j_plus_2
    FROM {{ ref('stg_meteo_foret') }}
)

SELECT
    mc.*,
    c.num_departement,
    mf_jour.niveau_j_plus_1,
    mf_jour.niveau_j_plus_2,
    mf_veille.niveau_j_plus_1 AS niveau_risque_veille,
    mf_avant_veille.niveau_j_plus_2 AS niveau_risque_avant_veille,
    ROUND(
        SUM(mc.precipitations_mm) OVER (
            PARTITION BY mc.code_insee
            ORDER BY mc.date
            ROWS BETWEEN 30 PRECEDING AND 1 PRECEDING
        ),
        2
    ) AS pluie_cumul_30j
FROM meteo_communes AS mc
INNER JOIN communes AS c
    ON mc.code_insee = c.code_insee
LEFT JOIN meteo_foret AS mf_jour
    ON c.num_departement = mf_jour.num_departement
   AND mc.date = mf_jour.date_publication
LEFT JOIN meteo_foret AS mf_veille
    ON c.num_departement = mf_veille.num_departement
   AND DATE_SUB(mc.date, INTERVAL 1 DAY) = mf_veille.date_publication
LEFT JOIN meteo_foret AS mf_avant_veille
    ON c.num_departement = mf_avant_veille.num_departement
   AND DATE_SUB(mc.date, INTERVAL 2 DAY) = mf_avant_veille.date_publication