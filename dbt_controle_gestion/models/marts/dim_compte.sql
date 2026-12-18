select id_compte, numero_compte, libelle_compte, type_compte
from {{ ref('stg_comptes') }}