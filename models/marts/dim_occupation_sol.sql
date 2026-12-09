SELECT
    {{ dbt_utils.generate_surrogate_key(['code_insee', 'annee']) }} AS id_occupation_sol,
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
    superficie_terrestre_ha,
    clc_323_maquis_ha,
    clc_334_zones_incendiees_ha
FROM {{ ref('int_occupation_sol_annuel') }}