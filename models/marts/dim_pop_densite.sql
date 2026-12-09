SELECT
    {{ dbt_utils.generate_surrogate_key(['code_insee', 'annee']) }} AS id_pop_densite,
    code_insee,
    annee,
    population,
    surface_ha,
    densite_hab_km2
FROM {{ ref('int_pop_densite_annuel') }}