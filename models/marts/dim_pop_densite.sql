SELECT
    {{ dbt_utils.generate_surrogate_key(['code_insee', 'annee']) }} AS id_pop_densite,
    code_insee,
    annee,
    population,
    surface_ha,
    densite_hab_km2,
    classe_population,
    classe_densite
FROM {{ ref('int_pop_densite_annuel') }}