# API Deployment

Run the commands from the `infrastructure` directory. For first-time setup, create the environment files.

```sh
cp -n .env.example .env
cp -n backend/.env.example backend/.env
cp -n backend/.env.postgres.example backend/.env.postgres
cp -n frontend/.env.example frontend/.env
cp -n ml-service/.env.example ml-service/.env
```

In the main `.env` file, set the published service images, the Caddy network name, and the domains. The production API runs at `https://api.enershift.app`, and Caddy forwards traffic to `backend:8080`. The network specified in `CADDY_NETWORK` must already exist, and the domain's DNS must point to the Caddy deployment.

Set the PostgreSQL password in `backend/.env.postgres` and the matching `DATABASE_URL` in `backend/.env`. When splitting an existing configuration, copy the `POSTGRES_DB`, `POSTGRES_USER`, and `POSTGRES_PASSWORD` values from the existing API environment file. Keep the existing Compose project name so that the same database volume is used.

In `backend/.env`, provide the R2 account endpoint, the name of an existing bucket, and S3 keys with access to that bucket. Leave `S3_REGION=auto` unchanged. RustFS test data is stored separately in the Backend repository's local Compose stack.

```sh
# When upgrading, set this to the existing project name.
export COMPOSE_PROJECT_NAME=enershift

production_compose() {
    docker compose -f docker-compose.yaml -f backend/docker-compose.yaml \
        -f backend/docker-compose.database.yaml -f backend/docker-compose.cache.yaml \
        -f frontend/docker-compose.yaml -f ml-service/docker-compose.yaml "$@"
}
production_compose config --quiet
production_compose up -d --wait
curl -fsS https://api.enershift.app/health
```
