select
    id_centre::int          as id_centre,
    trim(code)              as code_centre,
    trim(nom)               as nom_centre,
    trim(responsable)       as responsable
from {{ source('raw', 'centres_cout') }}
