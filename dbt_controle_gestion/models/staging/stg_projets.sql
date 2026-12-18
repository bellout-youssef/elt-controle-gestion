select
    id_projet::int          as id_projet,
    trim(code)              as code_projet,
    trim(nom)               as nom_projet,
    upper(trim(statut))     as statut_projet
from {{ source('raw', 'projets') }}
