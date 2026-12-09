-- propage chaque millésime CLC jusqu'au millésime suivant et celui de 2018 sur les années postérieures
-- pas de donnée pour les années antérieures à 1990

WITH grille AS (
    SELECT
        code_insee,
        num_departement,
        annee
    FROM {{ ref('int_grille_commune_annee') }}
),

corine AS (
    SELECT *
    FROM {{ ref('stg_corine') }}
)

SELECT
    g.code_insee,
    g.num_departement,
    g.annee,

    LAST_VALUE(c.base_source IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS base_source,

    LAST_VALUE(c.clc_1_artificialise_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_1_artificialise_ha,

    LAST_VALUE(c.clc_2_agricole_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_2_agricole_ha,

    LAST_VALUE(c.clc_31_forets_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_31_forets_ha,

    LAST_VALUE(c.clc_32_maquis_arbustif_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_32_maquis_arbustif_ha,

    LAST_VALUE(c.clc_33_espaces_ouverts_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_33_espaces_ouverts_ha,

    LAST_VALUE(c.clc_4_zones_humides_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_4_zones_humides_ha,

    LAST_VALUE(c.clc_5_surfaces_eau_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_5_surfaces_eau_ha,

    LAST_VALUE(c.clc_eaux_continentales_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_eaux_continentales_ha,

    LAST_VALUE(c.superficie_terrestre_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS superficie_terrestre_ha,

    LAST_VALUE(c.clc_323_maquis_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_323_maquis_ha,

    LAST_VALUE(c.clc_334_zones_incendiees_ha IGNORE NULLS) OVER (
        PARTITION BY g.code_insee
        ORDER BY g.annee ASC
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS clc_334_zones_incendiees_ha

FROM grille AS g
LEFT JOIN corine AS c
    ON g.code_insee = c.code_insee
   AND g.annee = c.annee