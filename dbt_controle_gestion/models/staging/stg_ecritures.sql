select
    id_ecriture::int                       as id_ecriture,
    date_ecriture::date                    as date_ecriture,
    date_trunc('month', date_ecriture::date) as mois,
    num_piece,
    id_centre::int                         as id_centre,
    id_compte::int                         as id_compte,
    id_projet::int                         as id_projet,
    libelle                                as libelle_ecriture,
    montant::number(14,2)                  as montant_reel,
    updated_at::timestamp_ntz              as updated_at,
    _airbyte_extracted_at                  as charge_le
from {{ source('raw', 'ecritures') }}
