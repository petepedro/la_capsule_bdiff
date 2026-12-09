{{ config(
    materialized='table',
    cluster_by=['annee', 'mois', 'jour']
) }}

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
FROM {{ ref('stg_dates') }}