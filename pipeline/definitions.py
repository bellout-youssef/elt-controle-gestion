import importlib.util, os, time
from pathlib import Path
import requests
from dagster import (AssetExecutionContext, AssetSpec, Definitions,
                     ScheduleDefinition, asset, define_asset_job, multi_asset)
from dagster_dbt import DbtCliResource, DbtProject, dbt_assets, get_asset_key_for_model

ROOT = Path(__file__).resolve().parent.parent

for line in (ROOT / ".env").read_text(encoding="utf-8").splitlines():
    if "=" in line and not line.startswith("#"):
        k, v = line.split("=", 1)
        os.environ.setdefault(k.strip(), v.strip())

# --- 1. Collecte : synchronisation Airbyte ERP -> Snowflake RAW ---
TABLES = ["budget", "ecritures", "centres_cout", "comptes", "projets"]

@multi_asset(specs=[AssetSpec(["raw", t], group_name="collecte", kinds={"airbyte"}) for t in TABLES])
def sync_airbyte(context: AssetExecutionContext):
    url = os.environ["AIRBYTE_URL"]
    rep = requests.post(f"{url}/applications/token", timeout=30, json={
        "client_id": os.environ["AIRBYTE_CLIENT_ID"],
        "client_secret": os.environ["AIRBYTE_CLIENT_SECRET"],
        "grant-type": "client_credentials"})
    if rep.status_code != 200:
        raise Exception(f"Authentification Airbyte refusée : {rep.text}")
    h = {"Authorization": f"Bearer {rep.json()['access_token']}"}
    job = requests.post(f"{url}/jobs", headers=h, timeout=30, json={
        "connectionId": os.environ["AIRBYTE_CONNECTION_ID"], "jobType": "sync"}).json()
    job_id = job["jobId"]
    context.log.info(f"Synchronisation Airbyte lancée (job {job_id})")
    while True:
        status = requests.get(f"{url}/jobs/{job_id}", headers=h, timeout=30).json()["status"]
        if status in ("succeeded", "failed", "cancelled"):
            break
        time.sleep(10)
    if status != "succeeded":
        raise Exception(f"Synchronisation Airbyte : {status}")
    context.log.info("Synchronisation Airbyte terminée")

# --- 2. Transformation : modèles + tests dbt ---
dbt_project = DbtProject(project_dir=ROOT / "dbt_controle_gestion", profiles_dir=Path.home() / ".dbt")
dbt_project.prepare_if_dev()

@dbt_assets(manifest=dbt_project.manifest_path)
def modeles_dbt(context: AssetExecutionContext, dbt: DbtCliResource):
    yield from dbt.cli(["build"], context=context).stream()

# --- 3. Cache : export des KPI vers Redis ---
@asset(deps=[get_asset_key_for_model([modeles_dbt], m) for m in ("fact_ecarts", "dim_centre_cout", "dim_compte")],
       group_name="cache", kinds={"redis"})
def kpi_redis(context: AssetExecutionContext):
    spec = importlib.util.spec_from_file_location("export_redis", ROOT / "pipeline" / "export_redis.py")
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    module.main()
    context.log.info("KPI exportés vers Redis")

# --- Job et planning ---
pipeline_complet = define_asset_job("pipeline_complet", selection="*")
planning_quotidien = ScheduleDefinition(job=pipeline_complet, cron_schedule="0 6 * * *")

defs = Definitions(
    assets=[sync_airbyte, modeles_dbt, kpi_redis],
    jobs=[pipeline_complet],
    schedules=[planning_quotidien],
    resources={"dbt": DbtCliResource(project_dir=dbt_project)},
)