select
    id_compte::int          as id_compte,
    trim(numero)            as numero_compte,
    trim(libelle)           as libelle_compte,
    upper(trim(type_compte)) as type_compte
from {{ source('raw', 'comptes') }}
