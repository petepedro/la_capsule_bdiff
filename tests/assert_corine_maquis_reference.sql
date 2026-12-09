-- vérifie que les 5 totaux régionaux de référence du maquis Corse (poste 323) en hectares
-- sont bien présents aussi dans dim_occupation_sol

WITH totaux_reels AS (
    SELECT
        annee,
        ROUND(SUM(clc_323_maquis_ha), 2) AS total_maquis_ha
    FROM {{ ref('dim_occupation_sol') }}
    WHERE annee IN (1990, 2000, 2006, 2012, 2018)
    GROUP BY annee
),

attendus AS (
    SELECT 1990 AS annee, 156223.42 AS attendu_ha UNION ALL
    SELECT 2000, 175970.71 UNION ALL
    SELECT 2006, 178980.08 UNION ALL
    SELECT 2012, 197968.24 UNION ALL
    SELECT 2018, 194280.38
)

SELECT
    a.annee,
    a.attendu_ha,
    r.total_maquis_ha
FROM attendus AS a
LEFT JOIN totaux_reels AS r
    ON a.annee = r.annee
WHERE r.total_maquis_ha IS NULL
   OR ABS(r.total_maquis_ha - a.attendu_ha) > 0.1