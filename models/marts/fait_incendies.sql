WITH bdiff AS (
    SELECT *
    FROM {{ ref('stg_bdiff') }}
),

causes AS (
    SELECT
        id_cause,
        cause
    FROM {{ ref('dim_causes_incendies') }}
),

meteo AS (
    SELECT
        id_meteo,
        code_insee,
        date
    FROM {{ ref('dim_meteo') }}
),

pop_densite AS (
    SELECT
        id_pop_densite,
        code_insee,
        annee
    FROM {{ ref('dim_pop_densite') }}
),

occupation_sol AS (
    SELECT
        id_occupation_sol,
        code_insee,
        annee
    FROM {{ ref('dim_occupation_sol') }}
)

SELECT
    -- Clé primaire & identifiants métier
    b.id_incendie,
    b.annee,
    b.numero_incendie,
    b.date_premiere_alerte,

    -- Clés étrangères vers les dimensions
    b.date_heure,
    b.code_insee,
    c.id_cause,
    m.id_meteo,
    pop.id_pop_densite,
    occ.id_occupation_sol,

    -- Catégorisation métier de la taille de l'incendie
    CASE
        WHEN b.surface_parcourue_ha IS NULL THEN 'Non renseignée'
        WHEN b.surface_parcourue_ha < 1.0 THEN 'Petit (< 1 ha)'
        WHEN b.surface_parcourue_ha < 10.0 THEN 'Moyen (1 à 9,99 ha)'
        WHEN b.surface_parcourue_ha < 100.0 THEN 'Grand (10 à 99,99 ha)'
        ELSE 'Mega (>= 100 ha)'
    END AS taille_incendie,

    -- 10 surfaces brûlées en km²
    b.surface_parcourue_ha,
    b.surface_foret_ha,
    b.surface_maquis_garrigues_ha,
    b.autres_surfaces_naturelles_hors_foret_ha,
    b.surfaces_non_boisees_ha,
    b.surfaces_agricoles_ha,
    b.autres_surfaces_ha,
    b.surface_autres_terres_boisees_ha,
    b.surfaces_non_boisees_naturelles_ha,
    b.surfaces_non_boisees_artificialisees_ha,

    -- Impact humain et matériel
    b.nb_deces,
    b.nb_batiments_totalement_detruits,
    b.nb_batiments_partiellement_detruits,

    -- Descripteurs complémentaires
    b.precision_surfaces,
    b.type_peuplement,
    b.deces_ou_batiments_touches,
    b.precision_donnee

FROM bdiff AS b
LEFT JOIN causes AS c
    ON b.cause = c.cause
LEFT JOIN meteo AS m
    ON b.code_insee = m.code_insee
   AND DATE(b.date_heure) = m.date
LEFT JOIN pop_densite AS pop
    ON b.code_insee = pop.code_insee
   AND b.annee = pop.annee
LEFT JOIN occupation_sol AS occ
    ON b.code_insee = occ.code_insee
   AND b.annee = occ.annee