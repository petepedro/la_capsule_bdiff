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
    ROUND(population / NULLIF(surface_ha / 100.0, 0), 2) AS densite_hab_km2 -- dentsité maintenue en h/km² (norme)
FROM pop_propagee