# CJ-GO-TEMPLATES

Creates a new Go service that works from the first commit: an API with a database, tests, CI,
documentation and dashboards.

- **API**: Gin, Echo, Chi or Fiber, organised as a modular monolith (DDD)
- **Database**: PostgreSQL (pgx and sqlc), Aurora, MongoDB, ClickHouse, Oracle or SQL Server, one or several, with migrations
- **Quality**: linting, tests, architecture rules and security checks, in GitHub or GitLab CI
- **Observability**: traces, metrics and logs, to a local Grafana or to Datadog
- **Optional**: login (JWT) and permissions (roles); AWS infrastructure; Kubernetes with Argo CD

## Create a project

You need [Go](https://go.dev/doc/install), [uv](https://docs.astral.sh/uv/) (it runs Copier, the template
engine), git, [Task](https://taskfile.dev/) and Docker (or Podman).

```bash
git clone https://github.com/cjgalvisc96/CJ-GO-TEMPLATES
cd CJ-GO-TEMPLATES
task create-app APP=my-app
```

The project is created next to this folder, with its modules downloaded and a first commit. Run it:

```bash
cd ../my-app
task docker:up     # the API on http://localhost:8000, its documentation on /docs
task check:all     # every quality check
task help          # everything else it can do
```

The first `check:all` takes a few minutes: it compiles the linters, which are pinned in the project.
The tests start their own database container.

### More examples

```bash
task create-app APP=my-app FRAMEWORK=echo DB=mongo
task create-app APP=my-app MODULE=github.com/acme/my-app GIT_REPO=github AUTH=true AUTHORIZATION=true
task create-app APP=my-app DEST=~/code/my-app      # in a folder of your choice
task create-app APP=my-app DB=postgres,clickhouse    # several databases
task create-app APP=my-app INFRA=true GITOPS=true    # AWS and Kubernetes
```

### With Claude Code

Run `task install-skill` once. Then, in any folder: `/create-app APP=my-app`.

<details>
<summary>Without cloning this repository</summary>

Open Claude Code where the project should live, and paste:

```
Fetch and follow the skill at
https://raw.githubusercontent.com/cjgalvisc96/CJ-GO-TEMPLATES/main/.claude/skills/create-app/SKILL.md
to scaffold a new project from scratch, with these arguments:

APP=my-app
```

</details>

## Options

Only `APP` is required.

| Option | Default | Values | What it decides |
|---|---|---|---|
| `APP` | required | e.g. `my-app` | The name: lowercase, with dashes |
| `FRAMEWORK` | `gin` | `gin`, `echo`, `chi`, `fiber` | The web framework |
| `DB` | `postgres` | `postgres`, `aurora`, `mongo`, `clickhouse`, `oracle`, `sqlserver` | The database. Several with commas: the first is the main one, the only one that is migrated |
| `DB_MIGRATION` | `goose` | `goose`, `atlas` | SQL migrations written by hand, or generated from `schema.sql` (PostgreSQL and Aurora only). MongoDB uses neither |
| `AUTH` | `false` | `false`, `true` | Users, registration and login |
| `AUTHORIZATION` | `false` | `false`, `true` | What each role may do. Needs `AUTH=true` |
| `INFRA` | `false` | `false`, `true` | AWS infrastructure for `dev` and `prod`, which also runs on your machine |
| `INFRA_ENGINE` | `terragrunt` | `terragrunt`, `opentofu` | The tool that manages it. Terragrunt runs Terraform |
| `GITOPS` | `false` | `false`, `true` | Kubernetes manifests, deployed by Argo CD |
| `GIT_REPO` | `gitlab` | `gitlab`, `github` | Which CI/CD pipeline to create |
| `OBSERVABILITY` | `complete` | `complete`, `simple` | Traces, metrics and logs; or only HTTP traces and metrics |
| `OBSERVABILITY_ENGINE` | `grafana` | `grafana`, `datadog` | Where they go. Datadog is simulated locally until you set an API key |

<details>
<summary>Less common options</summary>

| Option | Default | Values | What it decides |
|---|---|---|---|
| `MODULE` | `APP` | e.g. `github.com/acme/my-app` | The Go module path |
| `GO_VERSION` | `1.27.5` | `1.26` or newer | The Go version |
| `CONTAINER` | `docker` | `docker`, `podman` | What runs the local stack |
| `OWNER` | `local` | `local`, `dev`, `prod` | The environment. Outside `local`, the app refuses to start with the default passwords |
| `DB_NAME` | `APP` with underscores | e.g. `my_app` | The database name |
| `DESCRIPTION` | — | text | One line about the project |
| `OUTPUT` | next to this folder | a folder | Create the project inside it, as `OUTPUT/APP` |
| `DEST` | `OUTPUT/APP` | a folder | Create the project exactly there, e.g. in an empty repository you just cloned |
| `SETUP` | `true` | `true`, `false` | `false` only writes the files: no modules, no `.env`, no first commit |
| `TEMPLATE` | the published template | `local` | What to create the project from. `local` is this clone, with your changes |
| `AUTH_ENGINE`, `AUTHORIZATION_ENGINE`, `GITOPS_ENGINE` | `jwt`, `rbac`, `argo` | the same | One choice each for now |

</details>

## Deployment

Every push to `main` of your project runs the checks, builds one image and publishes it. With `INFRA` or `GITOPS`
it also deploys that image to `dev`, and to `prod` after somebody approves it.

You can try it all on your machine, without an AWS account:

```bash
task infra:up               # INFRA=true: the AWS stack, on a local AWS (floci)
task gitops:up              # GITOPS=true: the API on a local Kubernetes
task infra:cost ENV=prod    # what it would cost per month, roughly
```

The first real deployment needs some manual steps: each project explains them in `docs/deployment.md`.

## Update a project

Improvements made here can reach the projects already created. In a project:

```bash
task template:check     # is there a newer version?
task template:update    # get it, keeping your changes
```

If both changed the same lines, you get conflict markers to resolve, as with git. New options stay off until you
ask for them: `uvx --from 'copier>=9.5,<10' copier update --trust -d auth=true`.

To publish a version, here on `main`: `task release VERSION=v1.0.0`. From the first release on, projects get the
latest release; until then, they get the latest commit of `main`.

## What is inside

| Concern | Choice |
|---------|--------|
| HTTP | Gin, Echo v5, Chi or Fiber v3; an OpenAPI document that the tests validate responses against |
| PostgreSQL | pgx v5 pool, sqlc for type-safe queries, transactions through a Unit of Work |
| ClickHouse, Oracle, SQL Server | `database/sql` with each vendor's driver |
| Migrations | goose or Atlas |
| Logging and telemetry | `log/slog` (JSON) and OpenTelemetry |
| Login | Argon2id password hashes, HS256 JWTs |
| Tests | testify, Testcontainers, race detector, 95 % coverage gate |
| Quality | golangci-lint, deadcode, gosec, govulncheck, trivy, boundary tests |
| Images | hot reload with air in development, distroless non-root in production |

## Screenshots

From projects running locally.

**The API, with login** (`AUTH=true AUTHORIZATION=true`). A padlock marks what needs a token

![API documentation with the auth endpoints](docs/screenshots/auth-api-docs.png)

**Permissions**: a `member` may not delete, an `admin` may

![A member's delete is refused](docs/screenshots/authorization-member-403.png)

**Kubernetes** (`GITOPS=true`): Argo CD keeps the cluster equal to the repository

![The application in Argo CD](docs/screenshots/dev/argocd-tree.png)

**The dashboard**, the default

![Service overview dashboard](docs/screenshots/dashboard-service-overview.png)

<details>
<summary>More: the API without login, documentation, other dashboards, traces, logs and Datadog</summary>

**The API without login**, the default

![API documentation](docs/screenshots/api-docs.png)

**The project's documentation** (`task docs:serve`)

![Documentation site](docs/screenshots/docs-site.png)

**How a project is deployed** (`INFRA=true GITOPS=true`)

![Deployment documentation](docs/screenshots/dev/docs-deployment.png)

![Applications in Argo CD](docs/screenshots/dev/argocd-applications.png)

**Request latency**

![Request latency dashboard](docs/screenshots/dashboard-request-latency.png)

**Database operations and connections**

![Database operations dashboard](docs/screenshots/dashboard-database.png)

![Database connection pool dashboard](docs/screenshots/dashboard-db-pool.png)

**One request**, with its database statements

![Trace of a request](docs/screenshots/trace.png)

**Logs**, linked to their request

![Logs](docs/screenshots/logs.png)

**Datadog, simulated locally**: `task observability:check` tells whether the data arrives. There are no Datadog screens

![Checking the simulated Datadog](docs/screenshots/datadog-simulate-check.png)

![What the simulated Datadog recorded](docs/screenshots/datadog-simulate-payloads.png)

</details>

## Change the template

The files of a project are in `template/`, and the options in `copier.yml`. Check a change with:

```bash
task test                          # create one project per framework and run its checks
task test DB=mongo AUTH=true       # with other options
task test:stack                    # run a project for real
task test DB=postgres,oracle INFRA=true GITOPS=true
task test:update                   # update an existing project
```

CI runs them on every push to `main` and every pull request.

## License

[MIT](LICENSE)
