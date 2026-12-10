-- pour combler les années sans recensement avec le dernier dispo
-- calcul de la densité de la pop au km²

WITH grille AS (
    SELECT
        code_insee,
        num_departement,
        surface_ha,
        annee
    FROM {{ ref('int_grille_commune_annee') }}
),

recensement AS (
    SELECT
        code_insee,
        annee,
        population
    FROM {{ ref('stg_recensement_pop') }}
),

pop_propagee AS (
    SELECT
        g.code_insee,
        g.num_departement,
        g.annee,
        g.surface_ha,
        LAST_VALUE(r.population IGNORE NULLS) OVER (
            PARTITION BY g.code_insee
            ORDER BY g.annee ASC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) AS population
    FROM grille AS g
    LEFT JOIN recensement AS r
        ON g.code_insee = r.code_insee
       AND g.annee = r.annee
)

SELECT
    code_insee,
    num_departement,
    annee,
    population,
    surface_ha,
    ROUND(population / NULLIF(surface_ha / 100.0, 0), 2) AS densite_hab_km2, -- dentsité maintenue en h/km² (norme)
    CASE
        WHEN population IS NULL THEN 'Non renseignée'
        WHEN population < 200 THEN '1 - Très petite (< 200 hab.)'
        WHEN population < 1000 THEN '2 - Petite (200 à 999 hab.)'
        WHEN population < 5000 THEN '3 - Moyenne (1 000 à 4 999 hab.)'
        ELSE '4 - Grande (>= 5 000 hab.)'
    END AS classe_population,

    CASE
        WHEN population IS NULL OR surface_ha IS NULL OR surface_ha = 0 THEN 'Non renseignée'
        WHEN (population / (surface_ha / 100.0)) < 15 THEN '1 - Très peu dense (< 15 hab/km²)'
        WHEN (population / (surface_ha / 100.0)) < 50 THEN '2 - Peu dense (15 à 49 hab/km²)'
        WHEN (population / (surface_ha / 100.0)) < 150 THEN '3 - Moyennement dense (50 à 149 hab/km²)'
        ELSE '4 - Dense (>= 150 hab/km²)'
    END AS classe_densite
FROM pop_propagee