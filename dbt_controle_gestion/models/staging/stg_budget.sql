select
    id_budget::int                         as id_budget,
    date_from_parts(annee, mois, 1)        as mois,
    id_centre::int                         as id_centre,
    id_compte::int                         as id_compte,
    id_projet::int                         as id_projet,
    montant::number(14,2)                  as montant_budget,
    version                                as version_budget
from {{ source('raw', 'budget') }}
