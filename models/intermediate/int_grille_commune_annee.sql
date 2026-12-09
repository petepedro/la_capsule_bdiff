-- table de référence exhaustive des communes et des années de 1968 (année de recensement de la pop utilisée pour l'année 1973)
-- 

WITH communes AS (
    SELECT
        code_insee,
        num_departement,
        surface_ha
    FROM {{ ref('stg_communes') }}
),

annees AS (
    SELECT annee
    FROM UNNEST(GENERATE_ARRAY(1968, 2025)) AS annee
)

SELECT
    c.code_insee,
    c.num_departement,
    c.surface_ha,
    a.annee
FROM communes AS c
CROSS JOIN annees AS a