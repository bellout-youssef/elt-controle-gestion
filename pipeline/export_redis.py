import json
import redis
import snowflake.connector
from cryptography.hazmat.primitives import serialization

KEY_PATH = r"C:\Users\HP\.snowflake\rsa_key.p8"

def snowflake_conn():
    with open(KEY_PATH, "rb") as f:
        pkey = serialization.load_pem_private_key(f.read(), password=None)
    der = pkey.private_bytes(serialization.Encoding.DER,
                             serialization.PrivateFormat.PKCS8,
                             serialization.NoEncryption())
    return snowflake.connector.connect(
        account="ycusrzy-qw55011", user="ELT_USER", private_key=der,
        role="ELT_ROLE", warehouse="ELT_WH",
        database="CONTROLE_GESTION", schema="MARTS")

QUERY = """
SELECT c.code_centre, c.nom_centre,
       SUM(f.montant_budget), SUM(f.montant_reel), SUM(f.ecart),
       ROUND(DIV0(SUM(f.ecart), SUM(f.montant_budget)) * 100, 2)
FROM fact_ecarts f
JOIN dim_centre_cout c USING (id_centre)
JOIN dim_compte k USING (id_compte)
WHERE k.type_compte = 'CHARGE' AND YEAR(f.date_mois) = 2026
GROUP BY 1, 2
"""

def main():
    r = redis.Redis(host="localhost", port=6379, decode_responses=True)
    with snowflake_conn() as conn:
        rows = conn.cursor().execute(QUERY).fetchall()
    classement = {}
    for code, nom, budget, reel, ecart, pct in rows:
        r.hset(f"kpi:centre:{code}", mapping={
            "nom": nom, "budget": float(budget), "reel": float(reel),
            "ecart": float(ecart), "ecart_pct": float(pct)})
        classement[code] = float(pct)
    r.delete("kpi:classement_depassement")
    r.zadd("kpi:classement_depassement", classement)
    r.set("kpi:derniere_maj", json.dumps({"centres": len(rows)}))
    print(f"{len(rows)} centres exportés vers Redis")

if __name__ == "__main__":
    main()