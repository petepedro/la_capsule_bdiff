WITH source AS (
    SELECT *
    FROM {{ source('incendies_corse_raw', 'bdiff_raw') }}
    WHERE UPPER(TRIM(CAST(`Département` AS STRING))) IN ('2A', '2B')
       OR LEFT(UPPER(TRIM(CAST(`Code INSEE` AS STRING))), 2) IN ('2A', '2B')
),

cleaned AS (
    SELECT
        SAFE_CAST(`Année` AS INT64) AS annee,
        TRIM(CAST(`Numéro` AS STRING)) AS numero_incendie,
        CASE
            WHEN LEFT(UPPER(TRIM(CAST(`Code INSEE` AS STRING))), 2) IN ('2A', '2B')
                THEN LEFT(UPPER(TRIM(CAST(`Code INSEE` AS STRING))), 2)
            ELSE UPPER(TRIM(CAST(`Département` AS STRING)))
        END AS num_departement,
        UPPER(TRIM(CAST(`Code INSEE` AS STRING))) AS code_insee,
        TRIM(CAST(`Nom de la commune` AS STRING)) AS nom_commune_bdiff,

        -- Horodatage exact et troncature à l'heure pour jointure dim_dates
        SAFE_CAST(`Date de première alerte` AS DATETIME) AS date_premiere_alerte,
        DATETIME_TRUNC(SAFE_CAST(`Date de première alerte` AS DATETIME), HOUR) AS date_heure,

        -- 5 surfaces déjà numériques en BQ -> conversion m² en ha (FLOAT64)
        SAFE_CAST(`Surface parcourue _m2_` AS FLOAT64) / 10000.0 AS surface_parcourue_ha,
        SAFE_CAST(`Surface forêt _m2_` AS FLOAT64) / 10000.0 AS surface_foret_ha,
        SAFE_CAST(`Surface maquis garrigues _m2_` AS FLOAT64) / 10000.0 AS surface_maquis_garrigues_ha,
        SAFE_CAST(`Autres surfaces naturelles hors forêt _m2_` AS FLOAT64) / 10000.0 AS autres_surfaces_naturelles_hors_foret_ha,
        SAFE_CAST(`Surfaces non boisées _m2_` AS FLOAT64) / 10000.0 AS surfaces_non_boisees_ha,

        -- 5 surfaces importées en STRING dans BQ -> nettoyage espaces, cast FLOAT64 et conversion m² en ha
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Surfaces agricoles _m2_` AS STRING)), ' \u00A0\u202F', ''), '') AS FLOAT64) / 10000.0 AS surfaces_agricoles_ha,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Autres surfaces _m2_` AS STRING)), ' \u00A0\u202F', ''), '') AS FLOAT64) / 10000.0 AS autres_surfaces_ha,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Surface autres terres boisées _m2_` AS STRING)), ' \u00A0\u202F', ''), '') AS FLOAT64) / 10000.0 AS surface_autres_terres_boisees_ha,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Surfaces non boisées naturelles _m2_` AS STRING)), ' \u00A0\u202F', ''), '') AS FLOAT64) / 10000.0 AS surfaces_non_boisees_naturelles_ha,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Surfaces non boisées artificialisées _m2_` AS STRING)), ' \u00A0\u202F', ''), '') AS FLOAT64) / 10000.0 AS surfaces_non_boisees_artificialisees_ha,

        -- Descripteurs et cause de l'incendie
        NULLIF(TRIM(CAST(`Précision des surfaces` AS STRING)), '') AS precision_surfaces,
        NULLIF(TRIM(CAST(`Type de peuplement` AS STRING)), '') AS type_peuplement,
        COALESCE(NULLIF(TRIM(CAST(`Nature` AS STRING)), ''), 'Inconnue') AS cause,
        NULLIF(TRIM(CAST(`Décès ou bâtiments touchés` AS STRING)), '') AS deces_ou_batiments_touches,

        -- 3 compteurs importés en STRING dans BQ -> nettoyage espaces et cast INT64
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Nombre de décès` AS STRING)), ' \u00A0\u202F', ''), '') AS INT64) AS nb_deces,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Nombre de bâtiments totalement détruits` AS STRING)), ' \u00A0\u202F', ''), '') AS INT64) AS nb_batiments_totalement_detruits,
        SAFE_CAST(NULLIF(TRANSLATE(TRIM(CAST(`Nombre de bâtiments partiellement détruits` AS STRING)), ' \u00A0\u202F', ''), '') AS INT64) AS nb_batiments_partiellement_detruits,

        NULLIF(TRIM(CAST(`Précision de la donnée` AS STRING)), '') AS precision_donnee
    FROM source
)

SELECT
    {{ dbt_utils.generate_surrogate_key(['CAST(annee AS STRING)', 'num_departement', 'numero_incendie']) }} AS id_incendie,
    *
FROM cleaned