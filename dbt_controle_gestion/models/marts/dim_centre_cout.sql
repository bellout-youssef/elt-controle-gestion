select id_centre, code_centre, nom_centre, responsable
from {{ ref('stg_centres_cout') }}