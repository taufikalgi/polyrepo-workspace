# Deployment Runbook

A shared Dokploy deployment process for the repositories in this workspace.

This document uses placeholders. Replace them per project. Never put real secrets, private domains, account IDs, or customer data here.

## Contents

- [Topology](#topology)
- [Dokploy projects](#dokploy-projects)
- [Build once and promote](#build-once-and-promote)
- [Domains and routing](#domains-and-routing)
- [Environment variables](#environment-variables)
- [Database and media](#database-and-media)
- [Migrations](#migrations)
- [Deploy runbook](#deploy-runbook)
- [Health checks and rollback](#health-checks-and-rollback)
- [Backups and security](#backups-and-security)
- [Repository responsibilities](#repository-responsibilities)
- [Before the first deployment](#before-the-first-deployment)

## Topology

```text
Internet
  |
  v
Dokploy / Traefik
  |-- <app-domain>/          -> web service (SSR)
  |-- <app-domain>/api/*     -> API service
  |-- <staging-domain>/      -> staging web
  |-- <staging-domain>/api/* -> staging API
  |
  |-- private Docker network
        |-- PostgreSQL
        |-- worker service
        |-- external S3/R2 media
```

Keep the web and API on the same origin. This keeps session cookies first-party and avoids CORS in the authentication path.

## Dokploy projects

Use separate Dokploy projects or environments for staging and production.

| Service | Dokploy type | Public | Notes |
|---|---|---|---|
| `<web-service>` | Application | Yes | Server-rendered web app |
| `<api-service>` | Application | Only through `/api` | HTTP API |
| `<worker-service>` | Application | No | Same API image, worker command |
| `<postgres-service>` | Database | No | Separate database per environment |
| Media | External object storage | No | Never local disk |

Separate applications allow independent deploys, health checks, logs, and resource limits. Do not put the whole stack in one Compose project unless there is a strong reason.

## Build once and promote

Build the image once, then deploy the same image digest to staging and production.

1. Pull request: run tests, lint, typecheck, and build.
2. Merge to `main`: build the image once.
3. Push it to the container registry with the commit SHA.
4. Deploy that image to staging.
5. Verify staging.
6. Tag a release and promote the same image digest to production.

Suggested tags:

```text
<registry>/<owner>/<api-repo>:sha-<commit>
<registry>/<owner>/<web-repo>:sha-<commit>
```

Prefer deploying an image digest. Do not rebuild separately for production.

If Dokploy builds from Git instead, deploy the same commit and record the image digest in the release notes. The build is less reproducible, but the commit must still match.

## Domains and routing

Use one origin per environment:

```text
https://<app-domain>/          web
https://<app-domain>/api/*     API
https://<staging-domain>/      staging web
https://<staging-domain>/api/* staging API
```

Use a Traefik path rule for `/api` when possible. If Dokploy cannot path-route, proxy `/api` through the web server. Do not expose the API on a separate public origin unless you accept the extra CORS and cookie work.

Production requirements:

- HTTPS only.
- HSTS.
- PostgreSQL not publicly exposed.
- Dokploy dashboard behind 2FA, an IP allowlist, or a VPN.
- Cloudflare is optional. If used, run Full (strict) TLS or DNS-only with Dokploy-managed certificates.

## Environment variables

Backend production:

```dotenv
APP_ENV=production
HTTP_ADDR=:8088
DATABASE_URL=postgres://<user>:<password>@<postgres-service>:5432/<database>?sslmode=<mode>
WEB_ORIGIN=https://<app-domain>
SESSION_SECRET=<strong-secret>
S3_ENDPOINT=<object-storage-endpoint>
S3_REGION=<region>
S3_BUCKET=<production-media-bucket>
S3_ACCESS_KEY=<secret>
S3_SECRET_KEY=<secret>
S3_FORCE_PATH_STYLE=<true-or-false>
SMTP_ADDR=<smtp-endpoint>
```

Frontend production:

```dotenv
API_URL=http://<api-service>:8088
NODE_ENV=production
```

The browser uses relative `/api/v1/...`. The web SSR server uses the internal `API_URL`. Never expose database credentials to the web service.

Staging must have its own database, media bucket or prefix, secrets, and domain. Do not share production data.

## Database and media

PostgreSQL:

- Use a separate database for staging and production.
- Do not expose it publicly.
- Schedule backups to object storage.
- Test a restore before launch.
- Keep daily, weekly, and monthly retention.
- Use expand/contract migrations so rollback does not require a destructive downgrade.

Media:

- Use S3, Cloudflare R2, or another object store.
- Do not store user uploads on a Dokploy local volume.
- Use separate buckets or prefixes per environment.
- Configure CORS for direct uploads.
- Serve public media through a CDN.
- Keep private assets in a private bucket with signed URLs.

## Migrations

Run migrations as a one-off release job, not on every API container start.

Deployment order:

1. Back up the database.
2. Run migrations with the same backend image.
3. Deploy the API.
4. Deploy the worker.
5. Deploy the web service.
6. Run smoke tests.

For a breaking API change:

1. Add the new schema and code while the old API still works.
2. Deploy the new API.
3. Migrate the web service.
4. Remove the old code and schema later.

This keeps rollback possible and lets staging and production overlap safely during rollout.

## Deploy runbook

### Staging

1. Merge the pull request to `main`.
2. Confirm CI passed.
3. Build and push the image once.
4. Deploy the image to the staging API.
5. Run migrations on the staging database.
6. Deploy the staging worker.
7. Deploy the staging web service.
8. Smoke test health, readiness, the changed endpoint, and the changed browser flow.
9. Record the image digest and test results in the release notes.

### Production

1. Create a release tag on the verified `main` commit.
2. Confirm the image digest matches staging.
3. Back up the production database.
4. Run migrations as a one-off job.
5. Deploy the production API.
6. Deploy the worker.
7. Deploy the production web service.
8. Smoke test health, readiness, authentication, and the changed flow.
9. Keep the previous image digest available for rollback.

Do not add commits, rebuild, or cherry-pick between staging verification and production deployment.

## Health checks and rollback

Health endpoints:

- API liveness: `/healthz`
- API readiness: `/readyz` with a database check
- Web liveness: `/healthz` with no API dependency

Dokploy should route traffic only after the container is healthy. If rolling deployments are available, keep at least two API and web replicas. If not, use a short maintenance window or a small blue/green deploy.

Rollback:

- Redeploy the previous image digest.
- Do not automatically roll back the database.
- Keep migrations backward compatible with the previous API.
- Restore from backup only when the data itself is damaged.

## Backups and security

- Back up PostgreSQL off the Dokploy host.
- Test a restore before launch and after major migrations.
- Encrypt backups and restrict access.
- Keep secrets in Dokploy environment variables, not Git.
- Rotate database passwords, session secrets, and provider keys.
- Restrict the Dokploy dashboard and SSH access.
- Expose only ports 80 and 443 publicly.
- Keep PostgreSQL on the private network.
- Add uptime checks, error monitoring, and alerts for failed deployments, unhealthy services, disk usage, certificate expiry, and backup failures.
- Enable preview deployments per pull request only if your Dokploy setup supports them and the cost is acceptable.

## Repository responsibilities

Each repository owns:

- its Dockerfile;
- its test and build commands;
- its CI workflow;
- its `.env.example`;
- its migrations and release commands;
- its health endpoint;
- its deployment documentation.

The workspace repository (`readme/`) owns only the shared runbook and development instructions. It never deploys the product and never stores runtime secrets.

## Before the first deployment

- [ ] Dockerfiles exist for the API and web service.
- [ ] The API exposes `/healthz` and `/readyz`.
- [ ] The web service exposes `/healthz`.
- [ ] CI runs tests, lint, typecheck, and build.
- [ ] CI builds and pushes an image tagged by commit SHA.
- [ ] Migrations run as a one-off release job.
- [ ] Staging and production use separate databases, buckets, and secrets.
- [ ] Object storage is external and configured for direct uploads.
- [ ] Backups run and a restore has been tested.
- [ ] Domains and TLS are configured.
- [ ] Dokploy dashboard access is restricted.
- [ ] Error and uptime monitoring are active.
- [ ] The rollback procedure has been tested.
