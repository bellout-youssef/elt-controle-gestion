select distinct
    mois                         as date_mois,
    year(mois)                   as annee,
    quarter(mois)                as trimestre,
    month(mois)                  as mois_num,
    to_char(mois, 'YYYY-MM')     as annee_mois
from {{ ref('stg_budget') }}