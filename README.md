# Pipeline ELT – Contrôle de gestion

Projet Big Data – Groupe 9 : Bellout Youssef, Badr Amail, Mohamed Amine Bensaid

Pipeline ELT qui compare le budget au réel et analyse les écarts par département, compte et période.

## Architecture

ERP (PostgreSQL) → **Airbyte** → **Snowflake** RAW → **dbt** (STAGING → MARTS) → **Redis** (cache KPI) et **Lightdash** (tableaux de bord), le tout orchestré par **Dagster**.

## Contenu

| Dossier / fichier | Rôle |
|---|---|
| `docker-compose.yml` | ERP PostgreSQL, Redis, Lightdash (+ sa base et MinIO) |
| `sources/init/01_init_erp.sql` | Génère les données de l'ERP simulé |
| `dbt_controle_gestion/` | Modèles dbt : staging (vues), marts (modèle en étoile), tests, métriques Lightdash |
| `pipeline/definitions.py` | Assets Dagster : Airbyte → dbt → Redis, job et planning quotidien |
| `pipeline/export_redis.py` | Export des KPI de Snowflake vers Redis |

## Lancer le projet

```powershell
docker compose up -d
docker start airbyte-abctl-control-plane   # Airbyte : http://localhost:8000
$env:DAGSTER_HOME = "C:\Users\HP\dagster_home"
dagster dev -f pipeline\definitions.py     # Dagster : http://localhost:3000
```

Lightdash : http://localhost:8080

## Secrets (non versionnés)

- `.env` : identifiants de l'API Airbyte
- `~/.dbt/profiles.yml` : connexion dbt → Snowflake
- `~/.snowflake/rsa_key.p8` : clé privée de l'utilisateur ELT_USER