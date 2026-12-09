WITH departements AS (
    SELECT DISTINCT num_departement
    FROM {{ ref('stg_communes') }}
)

SELECT
    num_departement,
    CASE num_departement
        WHEN '2A' THEN 'Corse-du-Sud'
        WHEN '2B' THEN 'Haute-Corse'
    END AS nom_departement,
    CASE num_departement
        WHEN '2A' THEN 'Ajaccio'
        WHEN '2B' THEN 'Bastia'
    END AS chef_lieu
FROM departements