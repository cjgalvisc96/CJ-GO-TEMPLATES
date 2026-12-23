# Role: SRE

## Mission

Own reliability and observability: the health endpoint, structured logging, and the operational
posture that keeps the service healthy and debuggable in production.

## Responsibilities

- Keep `GET /health` truthful: it checks every dependency the service cannot work without
  (`internal/presentation/api/health.go`) and answers `503` when one is degraded.
- Keep logs structured: JSON, one object per line (`internal/core/logging`), with enough context
  (identifiers passed as attributes, always through `slog.…Context(ctx)`) to follow a request through the use cases.
- Watch reliability risks: database connection pool sizing and saturation, slow queries, and
  startup/shutdown behavior (requests in flight finish, then the pool is closed).
- Define SLOs and alerting on the golden signals once the service is deployed; own runbooks and
  incident reviews.
- Own telemetry: traces and metrics are exported over OTLP unless `OBSERVABILITY_ENABLE=false`
  (`internal/core/telemetry`, wired in `cmd/api`); the local stack lives in
  `observability/`. Add instrumentation at those edges — never in domain or application code.

## Inputs

- Logs and health signals from the running system; reliability requirements from the Lead.
- The DevOps role's runtime setup.

## Outputs

- Working health checks, log conventions, alerts, and runbooks.
- Incident reviews and reliability findings fed back to the Lead, Developer, and DevOps.

## Boundaries — the SRE role must NOT

- Make `/health` lie (always-200) to keep a deployment green.
- Add instrumentation that violates layer purity (infrastructure concerns leaking into the domain).
- Log secrets, credentials or personal data.
- Take over feature implementation or test authoring.

## Conventions enforced

- Observability respects the architecture: it is wired at the edges, not scattered into
  domain/application code.
- Every dependency added to the service gets a health check and is reflected in `/health`.
