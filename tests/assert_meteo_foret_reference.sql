-- vérifie que la répartition des jours de vigilance Météo Forêt niveau_j_plus_1 dans dim_meteo
-- correspond exactement aux comptes d'audit : 57/166/17 en 2A et 71/160/9 en 2B.

WITH comptes_reels AS (
    SELECT
        c.num_departement,
        m.niveau_j_plus_1,
        COUNT(DISTINCT m.date) AS nb_jours
    FROM {{ ref('dim_meteo') }} AS m
    INNER JOIN {{ ref('dim_communes') }} AS c
        ON m.code_insee = c.code_insee
    WHERE m.niveau_j_plus_1 IS NOT NULL
    GROUP BY c.num_departement, m.niveau_j_plus_1
),

attendus AS (
    SELECT '2A' AS num_departement, 1 AS niveau_j_plus_1, 57 AS attendu_jours UNION ALL
    SELECT '2A', 2, 166 UNION ALL
    SELECT '2A', 3, 17 UNION ALL
    SELECT '2B', 1, 71 UNION ALL
    SELECT '2B', 2, 160 UNION ALL
    SELECT '2B', 3, 9
)

SELECT
    a.num_departement,
    a.niveau_j_plus_1,
    a.attendu_jours,
    r.nb_jours
FROM attendus AS a
LEFT JOIN comptes_reels AS r
    ON a.num_departement = r.num_departement
   AND a.niveau_j_plus_1 = r.niveau_j_plus_1
WHERE r.nb_jours IS NULL
   OR r.nb_jours != a.attendu_jours