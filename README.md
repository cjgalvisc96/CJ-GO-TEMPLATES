# CJ-GO-TEMPLATES

Scaffolds a new Go service — a DDD modular monolith with Gin, Echo, Chi or Fiber, on PostgreSQL
(pgx + sqlc), MongoDB or DynamoDB — that passes its own lint, test and architecture gates from the
first commit.

There are two ways to use it: the **skill** (from any machine, no clone needed) and the **task**
(from a clone of this repository). Both take the same variables.

## Variables

| Variable | Meaning | Default |
|----------|---------|---------|
| `APP` | Application name in kebab-case, e.g. `my-app` | required |
| `FRAMEWORK` | `gin`, `echo`, `chi` or `fiber` | `gin` |
| `MODULE` | Go module path, e.g. `github.com/acme/my-app` | `APP` |
| `GO_VERSION` | `1.26` or newer, as `1.x` or `1.x.y` | `1.27.5` |
| `GIT_REPO` | `github` or `gitlab` — which CI pipeline is generated | `gitlab` |
| `DB` | `postgres`, `mongo` or `dynamo` | `postgres` |
| `DB_NAME` | Database name (not used by DynamoDB) | `APP` with underscores |
| `DB_MIGRATION` | Migration tool for PostgreSQL: `goose` (SQL files written by hand, embedded in a `migrate` binary) or `atlas` (SQL files generated from `schema.sql`, Atlas Community edition) | `goose` |
| `CONTAINER` | `docker` or `podman` — engine used by the local stack | `docker` |
| `OWNER` | Environment: `local`, `dev` or `prod` | `local` |
| `OBSERVABILITY` | `simple`: HTTP traces and metrics with one dashboard. `complete`: adds database spans, logs (Loki), a `/metrics` endpoint and more dashboards | `complete` |
| `OBSERVABILITY_ENGINE` | Where telemetry goes: `grafana` (local Tempo, Prometheus, Loki and Grafana with dashboards) or `datadog` (an OpenTelemetry Collector forwards to Datadog; needs `DD_API_KEY`) | `grafana` |
| `DESCRIPTION` | One-line project description | — |
| `SETUP=false` | Only render the files (skip `go mod tidy`, `.env`, `git init`, first commit) | — |

## 1. The skill — from any machine

Needs [Go](https://go.dev/doc/install), [uv](https://docs.astral.sh/uv/) (it runs Copier, the template
engine), git and [Task](https://taskfile.dev/). Open Claude Code in
the directory where the project should live (an empty clone of the new repository, or its parent
folder) and paste:

```
Fetch and follow the skill at
https://raw.githubusercontent.com/cjgalvisc96/CJ-GO-TEMPLATES/main/.claude/skills/create-app/SKILL.md
to scaffold a new project from scratch, with these arguments:

APP=my-app FRAMEWORK=gin DB=postgres CONTAINER=docker OWNER=local OBSERVABILITY=complete OBSERVABILITY_ENGINE=grafana
```

The skill also accepts `DEST=<dir>` to name the project directory. Without it, the project goes
into the current directory when that is a blank repository, or into `./my-app` otherwise.

To get a `/create-app` command instead of pasting the prompt, clone this repository once on that
machine and run `task install-skill`. Then, in any project:

```
/create-app APP=my-app
```

## 2. The task — from a clone of this repository

Needs [Go](https://go.dev/doc/install), [uv](https://docs.astral.sh/uv/) (it runs Copier, the template
engine), git and [Task](https://taskfile.dev/).

```bash
task create-app APP=my-app                      # Gin on PostgreSQL
task create-app APP=my-app FRAMEWORK=echo MODULE=github.com/acme/my-app GIT_REPO=github
task create-app APP=my-app FRAMEWORK=chi DB=mongo CONTAINER=podman OWNER=dev
task create-app APP=my-app FRAMEWORK=fiber DEST=~/code/my-app
```

The task also accepts:

| Variable | Meaning |
|----------|---------|
| `OUTPUT` | Parent directory; the project goes in `OUTPUT/APP`. Default: next to this repository. |
| `DEST` | Exact project directory instead of `OUTPUT`, e.g. a freshly cloned empty repository. |
| `TEMPLATE=local` | Render this clone, uncommitted changes included, instead of the published template. |

## After generating

The modules are downloaded and `.env` is seeded. A new directory also gets a git repository with a
first commit; in an existing repository the files are left for you to commit.

```bash
cd my-app
task docker:up     # database and API on http://localhost:8000 (podman:up with CONTAINER=podman)
task docker:smoke
task check:all     # golangci-lint, build, deadcode, sqlc, tests + coverage, architecture
task docs:serve    # the project's documentation site
```

The integration tests start a throwaway container of the chosen database, so the container engine
has to be running. The linters and generators are pinned in the project's `Taskfile.yml` and
compiled the first time they are used, so the first `check:all` takes a few minutes.

Every PostgreSQL project also gets migrations, through goose by default or Atlas with
`DB_MIGRATION=atlas`. Every project gets an observability stack (`simple` or `complete`) that is on
by default (`OBSERVABILITY_ENABLE=false` turns it off), and its own `README.md` and `docs/`
describing layout, API and conventions.

With the default engine, `grafana`, the dashboards are on <http://localhost:3000>. A project
generated with `OBSERVABILITY_ENGINE=datadog` can be tested with no Datadog account:
`DD_SIMULATE=true` in `.env` sends everything to a local fake Datadog intake, and
`task observability:check` tells whether traces, metrics and logs arrive.

## What is inside

| Concern | Choice |
|---------|--------|
| HTTP | Gin, Echo v5, Chi or Fiber v3; an OpenAPI document that the tests validate responses against |
| PostgreSQL | pgx v5 pool, sqlc for type-safe queries, transactions through a Unit of Work |
| Migrations | goose or Atlas |
| Logging and telemetry | `log/slog` (JSON) and OpenTelemetry |
| Tests | testify, Testcontainers, race detector, 95 % coverage gate |
| Quality | golangci-lint, deadcode, govulncheck, boundary tests |
| Images | hot reload with air in development, distroless non-root in production |

## What a generated project looks like

Captured with Playwright from a project generated with `APP=orders-api` and the defaults, running
locally with a few minutes of traffic.

**API documentation** (served by the app)

![API documentation](docs/screenshots/api-docs.png)

**Project documentation site** (`task docs:serve`)

![Documentation site](docs/screenshots/docs-site.png)

**Service overview dashboard** — request rate, errors, latency, database operations and logs

![Service overview dashboard](docs/screenshots/dashboard-service-overview.png)

**Request latency per route**

![Request latency dashboard](docs/screenshots/dashboard-request-latency.png)

**Database operations and connection pool**

![Database operations dashboard](docs/screenshots/dashboard-database.png)

![Database connection pool dashboard](docs/screenshots/dashboard-db-pool.png)

**A request's trace**, with its database statements

![Trace of a request](docs/screenshots/trace.png)

**Logs**, each linked to its trace

![Logs](docs/screenshots/logs.png)

### Datadog, simulated locally

With `OBSERVABILITY_ENGINE=datadog`, `task observability:check` sends a request round-trip and
tells whether traces, metrics and logs arrive at the local fake intake. It records what Datadog
would receive; it has no Datadog screens.

![Checking the simulated Datadog](docs/screenshots/datadog-simulate-check.png)

![What the simulated Datadog recorded](docs/screenshots/datadog-simulate-payloads.png)

## Changing the template

The project tree is in `template/` and the questions are in `copier.yml`. Check a change with:

```bash
task test                      # generate an app per framework and run its quality gate
task test FRAMEWORK=echo       # just one
task test DB=mongo             # another database
```

`task test` renders this clone as it is on disk. The skill and `task create-app` render the
published template, so push before expecting a change to show up in new projects.
