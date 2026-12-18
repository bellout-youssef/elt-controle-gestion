with budget as (
    select mois, id_centre, id_compte, id_projet, sum(montant_budget) as montant_budget
    from {{ ref('stg_budget') }}
    group by 1, 2, 3, 4
),
reel as (
    select mois, id_centre, id_compte, id_projet, sum(montant_reel) as montant_reel
    from {{ ref('stg_ecritures') }}
    group by 1, 2, 3, 4
),
dernier_mois as (
    select max(mois) as mois_max from {{ ref('stg_ecritures') }}
),
jointure as (
    select
        coalesce(b.mois, r.mois)             as date_mois,
        coalesce(b.id_centre, r.id_centre)   as id_centre,
        coalesce(b.id_compte, r.id_compte)   as id_compte,
        coalesce(b.id_projet, r.id_projet)   as id_projet,
        coalesce(b.montant_budget, 0)        as montant_budget,
        coalesce(r.montant_reel, 0)          as montant_reel
    from budget b
    full outer join reel r
      on b.mois = r.mois and b.id_centre = r.id_centre
     and b.id_compte = r.id_compte and b.id_projet = r.id_projet
)
select
    to_char(j.date_mois, 'YYYYMM') || '-' || j.id_centre || '-' || j.id_compte || '-' || j.id_projet as id_ecart,
    j.*,
    j.montant_reel - j.montant_budget                                   as ecart,
    round(div0(j.montant_reel - j.montant_budget, j.montant_budget) * 100, 2) as ecart_pct,
    case
        when c.type_compte = 'CHARGE'  and j.montant_reel <= j.montant_budget then true
        when c.type_compte = 'PRODUIT' and j.montant_reel >= j.montant_budget then true
        else false
    end                                                                 as ecart_favorable
from jointure j
join {{ ref('stg_comptes') }} c on c.id_compte = j.id_compte
where j.date_mois <= (select mois_max from dernier_mois)