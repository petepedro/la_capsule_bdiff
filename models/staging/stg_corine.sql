WITH source AS (
    SELECT *
    FROM {{ source('incendies_corse_raw', 'corine') }}
),

filtered AS (
    SELECT
        UPPER(TRIM(NUM_COM)) AS code_insee,
        CAST(TRIM(ANNEE) AS INT64) AS annee,
        TRIM(base) AS base_source,

        -- Catégorie 1 : Territoires artificialisés (11 postes)
        (
            COALESCE(CLC_111, 0.0) + COALESCE(CLC_112, 0.0) +
            COALESCE(CLC_121, 0.0) + COALESCE(CLC_122, 0.0) + COALESCE(CLC_123, 0.0) + COALESCE(CLC_124, 0.0) +
            COALESCE(CLC_131, 0.0) + COALESCE(CLC_132, 0.0) + COALESCE(CLC_133, 0.0) +
            COALESCE(CLC_141, 0.0) + COALESCE(CLC_142, 0.0)
        ) AS clc_1_artificialise_ha,

        -- Catégorie 2 : Territoires agricoles (11 postes)
        (
            COALESCE(CLC_211, 0.0) + COALESCE(CLC_212, 0.0) + COALESCE(CLC_213, 0.0) +
            COALESCE(CLC_221, 0.0) + COALESCE(CLC_222, 0.0) + COALESCE(CLC_223, 0.0) +
            COALESCE(CLC_231, 0.0) +
            COALESCE(CLC_241, 0.0) + COALESCE(CLC_242, 0.0) + COALESCE(CLC_243, 0.0) + COALESCE(CLC_244, 0.0)
        ) AS clc_2_agricole_ha,

        -- Catégorie 31 : Forêts (3 postes)
        (
            COALESCE(CLC_311, 0.0) + COALESCE(CLC_312, 0.0) + COALESCE(CLC_313, 0.0)
        ) AS clc_31_forets_ha,

        -- Catégorie 32 : Milieux à végétation arbustive et/ou herbacée, dont 324 (4 postes)
        (
            COALESCE(CLC_321, 0.0) + COALESCE(CLC_322, 0.0) + COALESCE(CLC_323, 0.0) + COALESCE(CLC_324, 0.0)
        ) AS clc_32_maquis_arbustif_ha,

        -- Catégorie 33 : Espaces ouverts, sans ou avec peu de végétation (5 postes)
        (
            COALESCE(CLC_331, 0.0) + COALESCE(CLC_332, 0.0) + COALESCE(CLC_333, 0.0) +
            COALESCE(CLC_334, 0.0) + COALESCE(CLC_335, 0.0)
        ) AS clc_33_espaces_ouverts_ha,

        -- Catégorie 4 : Zones humides (5 postes)
        (
            COALESCE(CLC_411, 0.0) + COALESCE(CLC_412, 0.0) +
            COALESCE(CLC_421, 0.0) + COALESCE(CLC_422, 0.0) + COALESCE(CLC_423, 0.0)
        ) AS clc_4_zones_humides_ha,

        -- Catégorie 5 : Surfaces en eau (5 postes, dont maritimes 521/522/523)
        (
            COALESCE(CLC_511, 0.0) + COALESCE(CLC_512, 0.0) +
            COALESCE(CLC_521, 0.0) + COALESCE(CLC_522, 0.0) + COALESCE(CLC_523, 0.0)
        ) AS clc_5_surfaces_eau_ha,

        -- Eaux continentales uniquement (pour calcul superficie terrestre = 41 postes)
        (COALESCE(CLC_511, 0.0) + COALESCE(CLC_512, 0.0)) AS clc_eaux_continentales_ha,

        -- Postes unitaires conservés pour test de non-régression (323) et vigilance ML (334)
        COALESCE(CLC_323, 0.0) AS clc_323_maquis_ha,
        COALESCE(CLC_334, 0.0) AS clc_334_zones_incendiees_ha

    FROM source
    WHERE LEFT(UPPER(TRIM(NUM_COM)), 2) IN ('2A', '2B')
      AND TRIM(base) IN (
          'CLC 1990',
          'CLC 2000 révisée',
          'CLC 2006 révisée',
          'CLC 2012 révisée',
          'CLC 2018'
      )
)

SELECT
    code_insee,
    annee,
    base_source,
    clc_1_artificialise_ha,
    clc_2_agricole_ha,
    clc_31_forets_ha,
    clc_32_maquis_arbustif_ha,
    clc_33_espaces_ouverts_ha,
    clc_4_zones_humides_ha,
    clc_5_surfaces_eau_ha,
    clc_eaux_continentales_ha,
    (
        clc_1_artificialise_ha +
        clc_2_agricole_ha +
        clc_31_forets_ha +
        clc_32_maquis_arbustif_ha +
        clc_33_espaces_ouverts_ha +
        clc_4_zones_humides_ha +
        clc_eaux_continentales_ha
    ) AS superficie_terrestre_ha,
    clc_323_maquis_ha,
    clc_334_zones_incendiees_ha
FROM filtered