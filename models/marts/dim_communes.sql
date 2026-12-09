SELECT
    code_insee,
    nom_commune,
    num_departement,
    latitude,
    longitude,
    altitude_centre AS altitude,
    surface_ha
FROM {{ ref('stg_communes') }}