select id_projet, code_projet, nom_projet, statut_projet
from {{ ref('stg_projets') }}