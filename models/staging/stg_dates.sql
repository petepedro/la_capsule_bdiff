SELECT
    date_heure,
    annee,
    mois,
    jour,
    heure,
    jour_nomme,
    is_semaine,
    is_ferie,
    saison
FROM {{ source('incendies_corse_raw', 'dates_raw') }}